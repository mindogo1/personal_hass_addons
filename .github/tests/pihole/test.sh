#!/bin/bash
# test.sh <old|new>: run the app the way Home Assistant's Supervisor does, under its AppArmor profile.
# "old" first fills an installation of the version before 2026.12.0 and updates it; "new" starts empty.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../pihole
image=pihole/pihole
profile=ci_pihole  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d) data=$(mktemp -d)
from=$1
results=() notes=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
note() { notes+=("NOTE $*"); }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }
brief() { grep -oE '(operation|name|comm|requested_mask|capname|family|sock_type|peer)="[^"]*"' | paste -sd' ' | sed 's/operation=/\n/g' | sed -E 's/[0-9]{3,}/N/g' | sort | uniq -c | sort -rn | head -40; }
inside() { docker exec app "$@"; }
ask() { docker run --rm --network apps --entrypoint dig $image:$tag +short +time=3 +tries=2 "$@" @app 2>/dev/null; }
config() { inside pihole-FTL --config "$1" 2>/dev/null; }
ready() { for _ in $(seq 90); do docker logs app 2>&1 | grep -q 'Version info' && return 0; sleep 1; done; return 1; }
answers() { for _ in $(seq 90); do [ -n "$(ask pi.hole)" ] && return 0; docker inspect -f '{{.State.Running}}' app | grep -q true || return 1; sleep 1; done; return 1; }
login() { inside curl -sS -m 10 -X POST http://127.0.0.1/api/auth -d "{\"password\":\"$1\"}" | jq -r 'select(.session.valid).session.sid // empty'; }
options() { echo "$1" | sudo tee "$data/options.json" >/dev/null; sudo chmod 600 "$data/options.json"; }
start() {  # start <image> <docker arguments>
  local run=$1; shift
  docker run -d --name app --hostname ci-pihole --network apps -e TZ=Europe/Vilnius --security-opt seccomp=unconfined "$@" \
    --tmpfs /dev/shm --oom-score-adj 200 -p 127.0.0.1:9080:80 -p 127.0.0.1:5353:53/udp -p 127.0.0.1:5353:53/tcp -v "$data:/data" "$run" >/dev/null && answers
}
new() { start new --security-opt "apparmor=$profile" && ready && for _ in $(seq 20); do inside curl -sS -o /dev/null http://127.0.0.1/api/auth 2>/dev/null && return 0; sleep 1; done; }
same() { local name=$1; shift; check "$name" [ "$1" = "$2" ]; [ "$1" = "$2" ] || note "$name: got '$1'"; }
dns_user() { inside ps -eo user,args | awk '/pihole-FTL no-daemon/ && !/capsh|awk|sh -c/{print $1; exit}'; }
keep_log() { docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; cat "$work/$1.log"; docker rm -f app >/dev/null; }

finish() {
  docker logs app > "$work/last.log" 2>&1 && { echo "--- last"; cat "$work/last.log"; }
  denied | brief > "$work/denied"
  echo "--- denied"; denied | tail -n 100
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}" "${notes[@]}" | tr -d '\r' | sed 's/\x1b\[[0-9;]*[A-Za-z]//g')
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(tail -qn 12 "$work"/*.log | cut -c1-220)"$'\n'"$(cut -c1-220 "$work/denied")"
  echo "--- results"; echo "$text"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m), $from::$text"
  [ $status = notice ]
  exit
}

tag=$(cat $app/LAST_TAG)
version=$(sed -n 's/^version: "\(.*\)"$/\1/p' $app/config.yaml)
check "the image is the version the updater knows" grep -qx "FROM $image:$tag" $app/Dockerfile
check "the version shown is that one, or a fix of this app on top" grep -qxE "${tag//./\\.}(\.[0-9]+)?" <<< "$version"
sed "s/^profile pihole /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
check "new app builds" docker build -q -t new $app
[ "$from" = old ] && check "old app builds" docker build -q -t old old_app
[[ ${results[*]} == *FAIL* ]] && finish
docker network create apps >/dev/null
sudo chown root:root "$data"; sudo chmod 755 "$data"

if [ "$from" = old ]; then
  options '{"TZ":"Europe/Vilnius","WEBPASSWORD":"ignored","DNSMASQ_LISTENING":"all","PIHOLE_DNS_1":"1.1.1.1","PIHOLE_DNS_2":"1.0.0.1","WILDCARDS":["*.wild.example=192.0.2.20"]}'
  check "old: starts" start old
  inside pihole setpassword old-password >/dev/null
  inside pihole-FTL --config dns.listeningMode ALL >/dev/null
  inside pihole-FTL --config dns.upstreams '["9.9.9.9"]' >/dev/null
  inside pihole-FTL --config dns.hosts '["192.0.2.10 nas.wild.example"]' >/dev/null
  inside pihole-FTL --config webserver.interface.theme lcars >/dev/null
  # Each change above restarts the DNS server, so keep trying until it takes this one
  for _ in $(seq 30); do inside pihole deny blocked.example >/dev/null 2>&1; sleep 1; [ "$(ask blocked.example)" = 0.0.0.0 ] && break; done
  same "old: is filled" "$(ask nas.wild.example) $(ask blocked.example)" "192.0.2.10 0.0.0.0"
  note "old: wildcard answer '$(ask any.wild.example)', user '$(dns_user)', crond '$(inside pgrep crond | wc -l)'"
  keep_log old

  # Supervisor drops options the new version doesn't know
  options '{"dns_servers":[],"WILDCARDS":["*.wild.example=192.0.2.20","broken entry","other.example=2001:db8::1","bad.example=1.2.3.999"]}'
  sudo dmesg -C
  check "starts after the update" new
  check "password is kept" [ -n "$(login old-password)" ]
  check "the old password option is not used" [ -z "$(login ignored)" ]
  same "DNS servers are kept" "$(config dns.upstreams)" "[ 9.9.9.9 ]"
  check "theme is kept" [ "$(config webserver.interface.theme)" = lcars ]
  check "blocked name is kept" [ "$(ask blocked.example)" = 0.0.0.0 ]
  check "local name is kept, and wins over the wildcard" [ "$(ask nas.wild.example)" = 192.0.2.10 ]
  password=old-password
else
  options '{"password":"new-password","dns_servers":["1.1.1.1","not a server","8.8.8.8#53"],"WILDCARDS":["*.wild.example=192.0.2.20",".other.example = 2001:db8::1","broken entry"]}'
  sudo dmesg -C
  check "starts" new
  check "password option works" [ -n "$(login new-password)" ]
  sid=$(login new-password)
  same "DNS server option works" "$(inside curl -sS -H "X-FTL-SID: $sid" http://127.0.0.1/api/config/dns/upstreams | jq -c .config.dns.upstreams)" '["1.1.1.1","8.8.8.8#53"]'
  same "only those DNS servers are used" "$(inside grep -h '^server=[0-9]' /etc/pihole/dnsmasq.conf | sort | tr '\n' ' ')" "server=1.1.1.1 server=8.8.8.8#53 "
  check "answers the whole network" [ "$(config dns.listeningMode)" = ALL ]
  password=new-password
fi

same "wildcard works" "$(ask any.wild.example)" 192.0.2.20
same "IPv6 wildcard works" "$(ask AAAA deep.any.other.example)" 2001:db8::1
check "wrong wildcards are skipped, not fatal" [ "$(docker logs app 2>&1 | grep -c 'Skipping wildcard')" = "$([ "$from" = old ] && echo 2 || echo 1)" ]
check "websites are found" [ -n "$(ask example.com)" ]
check "answers on the published port" [ -n "$(docker run --rm --network host --entrypoint dig $image:$tag +short -p 5353 example.com @127.0.0.1)" ]
check "web page opens" [ "$(curl -sSL -o /dev/null -w '%{http_code}' http://127.0.0.1:9080/admin/)" = 200 ]
same "DNS server doesn't run as root" "$(dns_user)" pihole
note "processes: $(inside ps -eo user,args | cut -c1-70 | tr '\n' ';')"
check "weekly blocklist update is scheduled" bash -c 'docker exec app crontab -l | grep -q updateGravity && docker exec app pgrep crond >/dev/null'
check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"

# Everyday use, to find anything the profile wrongly denies
job=$(inside crontab -l | grep updateGravity | cut -d' ' -f6-)
check "the scheduled blocklist update succeeds" inside sh -c "$job; grep -q Done /var/log/pihole/pihole_updateGravity.log"
note "update log: $(inside tail -n 4 /var/log/pihole/pihole_updateGravity.log 2>&1 | tr '\n' ';')"
blocked=$(inside pihole-FTL sqlite3 -ni /etc/pihole/gravity.db 'select count(*) from gravity' 2>&1)
note "names on the blocklist: $blocked"
[ "$from" = new ] && check "default blocklist is in use" [ "$blocked" -gt 1000 ]
check "log clean-up works" inside /usr/sbin/logrotate -f /etc/logrotate.d/pihole
login_after=$(login $password); check "still works after the log clean-up" [ -n "$login_after" ]
check "update check works" inside pihole updatechecker
sid=$(login $password)
api() { inside curl -sS -m 60 -H "X-FTL-SID: $sid" "$@"; }
check "settings can be exported" inside sh -c "curl -sS -m 60 -H 'X-FTL-SID: $sid' -o /tmp/t.zip http://127.0.0.1/api/teleporter && unzip -tq /tmp/t.zip"
check "settings can be imported" [ "$(api -o /dev/null -w '%{http_code}' -F file=@/tmp/t.zip http://127.0.0.1/api/teleporter)" = 200 ]
sleep 5
check "a name can be blocked on the web page" [ "$(api -o /dev/null -w '%{http_code}' -X POST -d '{"domain":"added.example"}' http://127.0.0.1/api/domains/deny/exact)" = 201 ]
sleep 3
check "and is then blocked" [ "$(ask added.example)" = 0.0.0.0 ]
check "a setting can be changed on the web page" [ "$(api -o /dev/null -w '%{http_code}' -X PATCH -d '{"config":{"dns":{"hosts":["192.0.2.11 printer.example","192.0.2.10 nas.wild.example"]}}}' http://127.0.0.1/api/config)" = 200 ]
answers; check "and is used" [ "$(ask printer.example)" = 192.0.2.11 ]

SECONDS=0; docker stop -t 10 app >/dev/null; note "stopped in $SECONDS s, exit code $(docker inspect -f '{{.State.ExitCode}}' app)"
check "stops by itself, without being killed" [ "$(docker inspect -f '{{.State.ExitCode}}' app)" != 137 ]
keep_log first-run
check "starts again" new
check "everything is still there" [ "$(ask printer.example)$(ask added.example)$(ask any.wild.example)" = 192.0.2.110.0.0.0192.0.2.20 ]
check "nothing Pi-hole needs was denied" [ -z "$(denied)" ]
note "denied: $(denied | brief | head -12 | tr '\n' ';')"

inside sh -c 'echo x > /usr/bin/planted; echo x > /data/options.json; echo x > /opt/pihole/gravity.sh' 2>/dev/null
check "writing elsewhere is refused" [ "$(denied | grep -cE 'name="/(usr/bin/planted|data/options.json|opt/pihole/gravity.sh)"')" -ge 3 ]
inside killall -9 pihole-FTL; sleep 8
check "a crash stops the app, so Home Assistant sees it" [ "$(docker inspect -f '{{.State.Running}}' app)" = false ]
finish
