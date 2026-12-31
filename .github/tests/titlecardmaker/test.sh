#!/bin/bash
# test.sh <old|new>: run the app as Home Assistant does, under its AppArmor profile.
# "old" first builds and fills the supporters' version (2.0-alpha.15.0) from its public source, then updates it.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../tcm-webui
image=ghcr.io/titlecardmaker/titlecardmaker
source=https://github.com/TitleCardMaker/TitleCardMaker
old_commit=07f8b376
profile=ci_tcm  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d) config=$(mktemp -d)
from=$1
results=() notes=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
note() { notes+=("NOTE $*"); }
client() { python3 client.py "$api" "$@" 2> "$work/client.err" || { echo "$1: $(tail -n 3 "$work/client.err")" | cut -c1-500 >> "$work/client"; return 1; }; }
healthy() { for _ in $(seq 150); do curl -fsS -o /dev/null http://127.0.0.1:4242/api/healthcheck 2>/dev/null && return 0; docker inspect -f '{{.State.Running}}' app | grep -q true || return 1; sleep 1; done; return 1; }
start() { docker run -d --name app --network apps -e TZ=Europe/Vilnius --security-opt seccomp=unconfined -p 127.0.0.1:4242:4242 -v "$config:/config" "$@" >/dev/null && healthy; }
new() { start --security-opt "apparmor=$profile" new; }
stop() { docker stop -t 10 app >/dev/null; code=$(docker inspect -f '{{.State.ExitCode}}' app); docker logs app > "$work/$1.log" 2>&1; echo "--- $1"; cat "$work/$1.log"; docker rm app >/dev/null; }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }
brief() { grep -oE '(operation|name|comm|requested_mask|capname|family|sock_type)="[^"]*"' | paste -sd' ' | sed 's/operation=/\n/g' | sed -E 's/[0-9]{3,}/N/g' | sort | uniq -c | sort -rn | head -25; }

finish() {
  docker logs app > "$work/last.log" 2>&1 && { echo "--- last"; cat "$work/last.log"; }
  echo "--- denied"; denied | brief
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}" "${notes[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && [ -s "$work/old.log" ] && text+=$'\n'"$(grep -vE '^[│╭╰ ]*$' "$work/old.log" | tail -n 30 | cut -c1-200)"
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
check "the image is fixed to one release" grep -qE "^FROM $image:latest@sha256:[0-9a-f]{64}$" $app/Dockerfile
sed "s/^profile tcm_webui /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
build_old() {  # needs Python 3.12 or newer with setuptools, and Debian 12 for its version of ImageMagick
  git clone -q --filter=blob:none "$source" "$work/old" && git -C "$work/old" checkout -q "$old_commit" \
    && cp old-main.py "$work/old/app-main.py" \
    && sed -i 's/python:3.11-slim/python:3.13-slim-bookworm/; s/python3\.11/python3.13/g; s/pip3 install -r requirements.txt/& "setuptools<81"/' "$work/old/Dockerfile" && docker build --progress plain -t old "$work/old" > "$work/build-old.log" 2>&1
}
if [ "$from" = old ]; then build_old & fi
check "new app builds" docker build -q -t new $app
check "the image contains the version shown" [ "$(docker run --rm --entrypoint cat new /tcm/backend/.version)" = "v$tag" ]
if [ "$from" = old ]; then check "old version builds" wait %1; fi
[[ ${results[*]} == *FAIL* ]] && finish
docker network create apps >/dev/null
docker run -d --name sonarr --network apps -v "$PWD/sonarr.py:/sonarr.py:ro" --entrypoint python3 new -u /sonarr.py >/dev/null
sudo chown root:root "$config"; sudo chmod 755 "$config"  # as Supervisor creates it

if [ "$from" = old ]; then
  api=/api
  check "old version starts" start old
  check "old version is filled" client fill
  note "old version calls itself $(curl -sS http://127.0.0.1:4242/api/settings/version)"
  stop old
fi
# A card type of your own that only the old version understands mustn't stop the start.
sudo mkdir -p "$config/card_types"
echo 'from modules.BaseCardType import BaseCardType' | sudo tee "$config/card_types/Outdated.py" >/dev/null
api=/api/v2
sudo dmesg -C
asked=$(docker logs sonarr 2>/dev/null | wc -l)
SECONDS=0
check "starts" new
note "ready after $SECONDS s"
[ "$from" = new ] && check "can be filled" client fill
check "series, fonts, templates and connections are there" client check
check "something can be added" client add Second
check "makes a card" client picture
check "makes a card with a downloaded card type" client picture Yozora/RetroTitleCard
check "converts an SVG logo" client logo
for folder in cards interfaces magick; do check "can write its $folder folder" docker exec -u 314 app sh -c "echo x > /tcm/backend/app/$folder/.objects/test"; done
check "web page opens" [ "$(curl -sSL -o /dev/null -w '%{http_code}' http://127.0.0.1:4242/)" = 200 ]
check "the image's health check works" docker exec app sh -c 'curl --fail http://0.0.0.0:4242/api/healthcheck'
check "TitleCardMaker doesn't run as root" [ "$(docker exec app sh -c 'cat /proc/[0-9]*/status' 2>/dev/null | awk '/^Name:/{n=$2} /^Uid:/{if (n ~ /python|uvicorn/) print $2}' | sort -u)" = 314 ]
check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"
check "webhooks are at the new address" client address /api/v2/webhooks/sonarr/cards there
check "and not at the old one" client address /api/webhooks/sonarr/cards gone
if [ "$from" = old ]; then
  check "the saved Sonarr address and key still work" [ "$(docker logs sonarr 2>/dev/null | wc -l)" -gt "$asked" ]
  check "the database was copied first" sudo sh -c "find '$config/backups' -name 'db.sqlite*' -size +0 | grep -q ."
fi
stop first-run
note "exit code after stopping: $code"
check "stops by itself, without being killed" [ "$code" != 137 ]

asked=$(docker logs sonarr 2>/dev/null | wc -l)
check "starts again" new
check "Sonarr is still connected" [ "$(docker logs sonarr 2>/dev/null | wc -l)" -gt "$asked" ]
check "everything is still there" client check
check "makes a card again" client picture
check "makes a card with a downloaded card type again" client picture Yozora/RetroTitleCard
check "the login can be turned on" client login
check "nothing TitleCardMaker needs was denied" [ -z "$(denied)" ]
sleep 6  # the kernel leaves out messages when there were many just before
docker exec app sh -c 'echo x > /tcm/planted; echo x > /usr/bin/planted; echo x > /etc/planted' 2>/dev/null
check "writing elsewhere is refused" [ "$(denied | grep -cE 'name="/(tcm|usr/bin|etc)/planted"')" -ge 3 ]
finish
