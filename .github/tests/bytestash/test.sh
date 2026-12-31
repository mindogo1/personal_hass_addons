#!/bin/bash
# test.sh <new|version>: run the app as Home Assistant does, under its AppArmor profile.
# With a version, first fill an installation of it and update that. The old app was the official image, unchanged.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../bytestash
image=ghcr.io/jordan-dalby/bytestash
profile=ci_bytestash  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d) data=$(mktemp -d)
from=$1
results=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
healthy() { for _ in $(seq 60); do curl -fsS -o /dev/null http://127.0.0.1:5000/api/auth/config 2>/dev/null && return 0; sleep 1; done; return 1; }
start() { docker run -d --name app -p 127.0.0.1:5000:"${port:-5000}" -v "$data:/data" "$@" >/dev/null && healthy; }
new() { start --security-opt "apparmor=$profile" new; }
stop() { docker stop -t 10 app >/dev/null; code=$(docker inspect -f '{{.State.ExitCode}}' app); docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; cat "$work/$1.log"; docker rm app >/dev/null; }
options() { echo "$1" | sudo tee "$data/options.json" >/dev/null; sudo chmod 600 "$data/options.json"; }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }

finish() {
  docker logs app 2>/dev/null | tee "$work/last.log"
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(tail -qn 12 "$work"/*.log | cut -c1-300)"$'\n'"$(denied | grep -oE '(operation|name|comm|requested_mask|capname|family)="[^"]*"' | paste -sd' ' | sed 's/operation=/\n/g' | sort | uniq -c | sort -rn | head -20)"
  echo "--- results"; echo "$text"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m), $from::$text"
  [ $status = notice ]
  exit
}

tag=$(cat $app/LAST_TAG)
version=$(sed -n 's/^version: "\(.*\)"$/\1/p' $app/config.yaml)
port=$(sed -n 's|^webui: "http://\[HOST\]:\[PORT:\([0-9]*\)\]/"$|\1|p' $app/config.yaml)
check "the image is the version the updater knows" grep -qx "FROM $image:$tag" $app/Dockerfile
check "the version shown is that one, or a fix of this app on top" grep -qxE "${tag//./\\.}(\.[0-9]+)?" <<< "$version"
check "new app builds" docker build -q -t new $app
sed "s/^profile bytestash /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
[[ ${results[*]} == *FAIL* ]] && finish
sudo chown root:root "$data"; sudo chmod 755 "$data"  # as Supervisor creates it
options '{}'  # what an old installation has

if [ "$from" != new ]; then
  check "old version starts" start "$image:$from"
  check "old version is filled" python3 client.py fill
  stop old
fi
sudo dmesg -C
check "starts" new
[ "$from" = new ] && check "first account and snippet can be made" python3 client.py fill
check "login and snippet are there" python3 client.py check
check "nothing opens without a login" python3 client.py locked
check "nobody else can sign up" python3 client.py signup 403
check "a snippet can be added" python3 client.py add Second
check "web page opens" [ "$(curl -sS -o "$work/page.html" -w '%{http_code}' http://127.0.0.1:5000/)" = 200 ]
script=$(grep -oE '/assets/[^"]*\.js' "$work/page.html" | head -1)
check "the page's own files load" curl -fsS -o /dev/null "http://127.0.0.1:5000${script:-/api/missing}"
check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"
key=$(sudo sha256sum "$data/snippets/.jwt_secret")
check "login key is private" [ "$(sudo stat -c %a "$data/snippets/.jwt_secret")" = 600 ]
stop first-run
check "stops cleanly" [ "$code" = 0 ]

options '{"allow_new_accounts":true}'
check "starts again" new
check "everything is still there" python3 client.py check
check "login key is unchanged" [ "$key" = "$(sudo sha256sum "$data/snippets/.jwt_secret")" ]
check "the option lets someone sign up" python3 client.py signup 200
check "nothing ByteStash needs was denied" [ -z "$(denied)" ]
docker exec app sh -c 'echo x > /data/options.json; echo x > /app/src/app.js; echo x > /run.sh' 2>/dev/null
check "writing elsewhere is refused" [ "$(denied | grep -cE 'name="/(data/options.json|app/src/app.js|run.sh)"')" -ge 3 ]
finish
