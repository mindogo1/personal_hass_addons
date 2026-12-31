#!/bin/bash
# test.sh <new|old version>: run the app as Home Assistant does, under its AppArmor profile.
# With an old version, first fill the app as it was packaged before 6.2.1 with that Wallos, then update it.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../wallos
image=bellamy/wallos
profile=ci_wallos  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d) data=$(mktemp -d)
from=$1
results=() notes=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
note() { notes+=("NOTE $*"); }
client() { python3 client.py "$@" 2> "$work/client.err" || { echo "$1: $(tail -n 3 "$work/client.err")" | cut -c1-600 >> "$work/client"; return 1; }; }
healthy() { for _ in $(seq 90); do curl -fsS -o /dev/null http://127.0.0.1:8282/login.php 2>/dev/null && return 0; docker inspect -f '{{.State.Running}}' app | grep -q true || return 1; sleep 1; done; return 1; }
start() { docker run -d --name app -e TZ=Europe/Vilnius --security-opt seccomp=unconfined -p 127.0.0.1:8282:80 -v "$data:/var/www/html/db" "$@" >/dev/null && healthy; }
new() { start --security-opt "apparmor=$profile" new; }
stop() { docker stop -t 10 app >/dev/null; code=$(docker inspect -f '{{.State.ExitCode}}' app); docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; cat "$work/$1.log"; docker rm app >/dev/null; }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }
brief() { grep -oE '(operation|name|comm|requested_mask|capname|family|sock_type)="[^"]*"' | paste -sd' ' | sed 's/operation=/\n/g' | sed -E 's/[0-9]{3,}/N/g' | sort | uniq -c | sort -rn | head -25; }
# shellcheck disable=SC2016
next_payment() { docker exec app php -r 'echo (new SQLite3("/var/www/html/db/wallos.db"))->querySingle("SELECT next_payment FROM subscriptions LIMIT 1");'; }
moved_on() { for _ in $(seq 30); do [[ "$(next_payment)" > "$(date -d yesterday +%F)" ]] && return 0; sleep 1; done; return 1; }
users() { docker exec app sh -c 'cat /proc/[0-9]*/status' 2>/dev/null | awk -v p="$1" '/^Name:/{n=$2} /^Uid:/{if (n == p && $2 != 0) print $2}' | sort -u | wc -l; }
job_ran() { for _ in $(seq 150); do docker exec app test -s /var/log/cron/sendverificationemails.log -o -f /var/log/cron/sendverificationemails.log && return 0; sleep 1; done; return 1; }

finish() {
  docker logs app > "$work/last.log" 2>&1 && { echo "--- last"; cat "$work/last.log"; }
  echo "--- denied"; denied | brief
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}" "${notes[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(cat "$work/client" 2>/dev/null)"$'\n'"$(denied | brief | cut -c1-200)"$'\n'"$(tail -qn 14 "$work"/*.log | cut -c1-220)"
  text=$(tr -d '\r' <<< "$text" | sed 's/\x1b\[[0-9;]*[A-Za-z]//g')
  echo "--- results"; echo "$text"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m), $from::$text"
  [ $status = notice ]
  exit
}

version=$(sed -n 's/^version: "\(.*\)"$/\1/p' $app/config.yaml) tag=$(cat $app/LAST_TAG)
check "the version shown is the one the updater knows, or a fix on top" grep -qxE "${tag//./\\.}(\.[0-9]+)?" <<< "$version"
check "the image is that version" grep -qx "FROM $image:$tag" $app/Dockerfile
sed "s/^profile wallos /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
build() { docker build --progress plain "$@" > "$work/build.log" 2>&1 || { grep -E '^#[0-9]+ [0-9.]+ ' "$work/build.log" | tail -n 15 >> "$work/client"; return 1; }; }
check "new app builds" build -t new $app
[ "$from" = new ] || check "old app builds" build -t old --build-arg "BUILD_FROM=$image:$from" old_app
[[ ${results[*]} == *FAIL* ]] && finish
sudo chown root:root "$data"; sudo chmod 755 "$data"  # as Supervisor creates it

if [ "$from" != new ]; then
  check "old version starts" start old
  check "old version is filled" client fill
  check "old version shows it" client check
  note "next payment in the old version: $(next_payment)"
  stop old
fi
sudo dmesg -C
SECONDS=0
check "starts" new
note "ready after $SECONDS s"
if [ "$from" = new ]; then
  check "the log shows the setup code" grep -qE 'Setup token for database restore: [0-9a-f]{64}' <(docker logs app 2>&1)
  check "can be filled" client fill
fi
check "subscription and logo are there" client check
check "logo is in the saved folder" sudo sh -c "ls '$data/logos' | grep -qE '(png|webp)$'"
check "data folder and sign-up are closed" client closed
check "a backup can be downloaded and put back" client restore
check "the image's health check works" docker exec app curl -fsS -o /dev/null http://127.0.0.1/health.php
check "web pages don't run as root" [ "$(users php-fpm)$(users nginx)" = 11 ]
check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"
check "scheduled jobs run" job_ran
for job in updatenextpayment.php updateexchange.php sendcancellationnotifications.php sendnotifications.php sendverificationemails.php \
  sendresetpasswordemails.php checkforupdates.php storetotalyearlycost.php cleanupresettokens.php "generaterecommendations.php weekly"; do
  check "job works: $job" docker exec app sh -c "timeout 100 php /var/www/html/endpoints/cronjobs/$job > /tmp/job.log 2>&1 || exit 1; ! grep -E 'Fatal|Warning' /tmp/job.log"
done
stop first-run
note "exit code after stopping: $code"
check "stops by itself, without being killed" [ "$code" != 137 ]

check "starts again" new
check "past payment dates move on" moved_on
note "next payment now: $(next_payment)"
check "everything is still there" client check
check "nothing Wallos needs was denied" [ -z "$(denied)" ]
sleep 6  # the kernel leaves out messages when there were many just before
docker exec app sh -c 'echo x > /var/www/html/planted.php; echo x > /usr/bin/planted; echo x > /etc/planted' 2>/dev/null
check "writing elsewhere is refused" [ "$(denied | grep -cE 'name="/(var/www/html|usr/bin|etc)/planted')" -ge 3 ]
finish
