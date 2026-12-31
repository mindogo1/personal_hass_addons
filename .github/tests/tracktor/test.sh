#!/bin/bash
# Update an old installation to this version the way Home Assistant does, and check that its data is still there.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../tracktor
image=ghcr.io/javedh-dev/tracktor
work=$(mktemp -d)
results=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
healthy() { for _ in $(seq 60); do curl -fsS -o /dev/null http://127.0.0.1:3000/api/health 2>/dev/null && return 0; sleep 1; done; return 1; }
start() { docker run -d --name app -p 127.0.0.1:3000:3000 -v "$data:/data" "$@" >/dev/null && healthy; }
stop() { docker stop -t 10 app >/dev/null; docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; tail -n 40 "$work/$1.log"; docker rm app >/dev/null; }

finish() {
  docker logs app 2>/dev/null
  printf '%s\n' "--- results" "${results[@]}"
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(tail -qn 5 "$work"/*.log 2>/dev/null | cut -c1-300)"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m)::$text"
  [ $status = notice ]
  exit
}

version=$(sed -n 's/^version: "\(.*\)"$/\1/p' $app/config.yaml)
check "the image is the version shown" grep -qx "FROM $image:$version" $app/Dockerfile
check "the updater knows this version" [ "$(cat $app/LAST_TAG)" = "$version" ]
check "new app builds" docker build -q -t new $app
check "old app builds" docker build -q -t old old_app
[[ ${results[*]} == *FAIL* ]] && finish

update() {  # update <name> <docker arguments for the old version>
  local name=$1; shift
  data=$work/data-$name; mkdir -p "$data"
  echo '{"body_size_limit":"50M"}' > "$data/options.json"
  sudo chown -R root:root "$data"
  check "$name: old version starts" start "$@"
  check "$name: old version is filled" python3 client.py fill "$work/$name.file"
  stop "$name-old"

  check "$name: new version starts" start new
  check "$name: login, vehicle and file are still there" python3 client.py check "$work/$name.file"
  check "$name: nothing opens without a login" python3 client.py locked
  check "$name: a notification service can be added" python3 client.py notifications
  check "$name: database was copied first" sudo test -s "$data/tracktor/tracktor.db.before-official-image"
  check "$name: key is private" [ "$(sudo stat -c '%a %s' "$data/tracktor/app_secret")" = "600 64" ]
  local before; before=$(sudo sha256sum "$data/tracktor/app_secret" "$data/tracktor/tracktor.db.before-official-image")
  stop "$name-new"

  check "$name: starts again" start new
  check "$name: data is there after a restart" python3 client.py check "$work/$name.file"
  check "$name: saved notification service still opens" python3 client.py notifications
  check "$name: key and copy are unchanged" [ "$before" = "$(sudo sha256sum "$data/tracktor/app_secret" "$data/tracktor/tracktor.db.before-official-image")" ]
  stop "$name-again"
}

update "old app" old
sudo mkdir -p "$work/data-2.2.1/tracktor/uploads"; sudo chown -R "$USER" "$work/data-2.2.1"
update "2.2.1" -e DB_PATH=/data/tracktor/tracktor.db -e UPLOADS_DIR=/data/tracktor/uploads $image:2.2.1

data=$work/data-empty; mkdir "$data"; echo '{}' > "$data/options.json"
check "new installation starts" start new
check "new installation works" python3 client.py fill "$work/empty.file"
check "new installation has nothing to copy" sudo test ! -e "$data/tracktor/tracktor.db.before-official-image"
stop empty
finish
