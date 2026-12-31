#!/bin/bash
# test.sh <old app|official|new> [version]
# Update an old installation to this version the way Home Assistant does, and check that its data is still there.
# "old app" builds the version with the packaging this app had up to 2.2.1. Its Node 20 can't build 2.2.0 or later.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../tracktor
image=ghcr.io/javedh-dev/tracktor
profile=ci_tracktor  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d)
from=$1 old=${2:-}
results=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
healthy() { for _ in $(seq 60); do curl -fsS -o /dev/null http://127.0.0.1:3000/api/health 2>/dev/null && return 0; sleep 1; done; return 1; }
start() { docker run -d --name app -p 127.0.0.1:3000:3000 -v "$data:/data" "$@" >/dev/null && healthy; }
new() { start --security-opt "apparmor=$profile" new; }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }
stop() { docker stop -t 10 app >/dev/null; docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; tail -n 40 "$work/$1.log"; docker rm app >/dev/null; }

finish() {
  docker logs app 2>/dev/null
  printf '%s\n' "--- results" "${results[@]}"
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(tail -qn 8 "$work"/*.log 2>/dev/null | cut -c1-300)"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m), $from $old::$text"
  [ $status = notice ]
  exit
}

tag=$(cat $app/LAST_TAG)
version=$(sed -n 's/^version: "\(.*\)"$/\1/p' $app/config.yaml)
check "the image is the version the updater knows" grep -qx "FROM $image:$tag" $app/Dockerfile
check "the version shown is that one, or a fix of this app on top" grep -qxE "${tag//./\\.}(\.[0-9]+)?" <<< "$version"
webui_port=$(sed -n 's|^webui: "http://\[HOST\]:\[PORT:\([0-9]*\)\]/"$|\1|p' $app/config.yaml)
build() { docker build --progress plain "$@" > "$work/build.log" 2>&1; }
check "new app builds" build -t new $app
sed "s/^profile tracktor /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
sudo dmesg -C
[ "$from" = "old app" ] && check "old app builds" build -t old --build-arg REF="$old" old_app
[[ ${results[*]} == *FAIL* ]] && finish

update() {  # update <name> <docker arguments for the old version>
  local name=$1; shift
  mkdir -p "$data"
  echo '{"body_size_limit":"50M"}' > "$data/options.json"
  sudo chown -R root:root "$data"
  check "$name: old version starts" start "$@"
  check "$name: old version is filled" python3 client.py fill "$work/$name.file"
  stop "$name-old"

  check "$name: new version starts" new
  check "$name: login, vehicle and file are still there" python3 client.py check "$work/$name.file"
  check "$name: nothing opens without a login" python3 client.py locked
  check "$name: a notification service can be added" python3 client.py notifications
  check "$name: database was copied first" sudo test -s "$data/tracktor/tracktor.db.before-official-image"
  check "$name: key is private" [ "$(sudo stat -c '%a %s' "$data/tracktor/app_secret")" = "600 64" ]
  local before; before=$(sudo sha256sum "$data/tracktor/app_secret" "$data/tracktor/tracktor.db.before-official-image")
  stop "$name-new"

  check "$name: starts again" new
  check "$name: data is there after a restart" python3 client.py check "$work/$name.file"
  check "$name: saved notification service still opens" python3 client.py notifications
  check "$name: key and copy are unchanged" [ "$before" = "$(sudo sha256sum "$data/tracktor/app_secret" "$data/tracktor/tracktor.db.before-official-image")" ]
  stop "$name-again"
}

data=$work/data
case $from in
  "old app") update "$old" old ;;
  official)
    mkdir -p "$data/tracktor/uploads"
    update "$old" -e DB_PATH=/data/tracktor/tracktor.db -e UPLOADS_DIR=/data/tracktor/uploads "$image:$old" ;;
  new)
    mkdir "$data"; echo '{}' > "$data/options.json"
    sudo chown -R root:root "$data"  # as Supervisor creates it
    check "new installation starts" new
    check "new installation works" python3 client.py fill "$work/empty.file"
    # What "Open Web UI" does, on a port the user chose
    docker run -d --name button --security-opt "apparmor=$profile" -p 127.0.0.1:3339:"$webui_port" -v "$data:/data" new >/dev/null; sleep 5
    check "Open Web UI leads to the login page" [ "$(curl -sSL -o "$work/page.html" -w '%{http_code} %{url_effective}' http://127.0.0.1:3339/)" = "200 http://127.0.0.1:3339/login" ]
    script=$(grep -oE '_app/immutable/entry/start[^"]*\.js' "$work/page.html" | head -1)
    check "the page's own files load" curl -fsS -o /dev/null "http://127.0.0.1:3339/${script:-missing}"
    docker rm -f button >/dev/null
    check "new installation is locked" python3 client.py locked
    check "new installation has nothing to copy" sudo test ! -e "$data/tracktor/tracktor.db.before-official-image"
    check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"
    ;;
esac
check "nothing Tracktor needs was denied" [ -z "$(denied)" ]
[ -n "$(denied)" ] && results+=("$(denied | grep -oE '(operation|name|comm|requested_mask|capname|family)="[^"]*"' | paste -sd' ' | sed 's/operation=/\n/g' | sort | uniq -c | sort -rn | head -20)")
if [ "$from" = new ]; then
  docker exec app sh -c 'echo x > /data/options.json; echo x > /app/build/index.js; echo x > /run.sh' 2>/dev/null
  check "writing elsewhere is refused" [ "$(denied | grep -cE 'name="/(data/options.json|app/build/index.js|run.sh)"')" -ge 3 ]
  stop empty
fi
finish
