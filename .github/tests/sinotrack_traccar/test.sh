#!/bin/bash
# Run the app the way Home Assistant's Supervisor does, under its AppArmor profile.
set -uo pipefail
cd "$(dirname "$0")"
app=../../../sinotrack_traccar
profile=ci_sinotrack_traccar  # Supervisor renames the profile too: <repository>_<slug>
work=$(mktemp -d)
results=()
pass() { results+=("PASS $1"); }
fail() { results+=("FAIL $1"); }
check() { local name=$1; shift; if "$@"; then pass "$name"; else fail "$name"; fi; }
denied() { sudo dmesg | grep 'apparmor="DENIED"' | grep "profile=\"$profile\""; }
received() { docker exec fake python3 -c 'import urllib.request as u; print(u.urlopen("http://127.0.0.1:5055/received").read().decode())'; }
wait_for() { for _ in $(seq "$2"); do docker logs app 2>&1 | grep -q "$1" && return 0; sleep 1; done; return 1; }

finish() {
  docker logs app > "$work/app.log" 2>&1
  echo "--- app log"; cat "$work/app.log"
  echo "--- denied"; denied
  printf '%s\n' "--- results" "${results[@]}"
  local text status=notice
  printf '%s\n' "${results[@]}" | grep -q ^FAIL && status=error
  text=$(printf '%s\n' "${results[@]}")
  # Shown on the run's page, so a failure can be read without the full log.
  [ $status = error ] && text+=$'\n'"$(tail -n 5 "$work/app.log")"$'\n'"$(denied | grep -oE '(operation|name|requested_mask|denied_mask|capname|family|sock_type)="[^"]*"' | paste -sd' ' | cut -c1-1500)"
  text=${text//'%'/'%25'}; text=${text//$'\n'/'%0A'}
  echo "::$status title=$(uname -m)::$text"
  [ $status = notice ]
  exit
}

sed "s/^profile sinotrack_traccar /profile $profile /" $app/apparmor.txt > "$work/profile"
check "profile loads" sudo apparmor_parser -r "$work/profile"
check "image builds" docker build -q -t app $app
[[ ${results[*]} == *FAIL* ]] && finish

# A private certificate authority, trusted by the app's container only
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Test CA" -keyout "$work/ca.key" -out "$work/ca.pem" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=242.sinotrack.com" -keyout "$work/key.pem" -out "$work/csr.pem" 2>/dev/null
printf '%s\n' "subjectAltName=DNS:242.sinotrack.com" "basicConstraints=critical,CA:FALSE" \
  "subjectKeyIdentifier=hash" "authorityKeyIdentifier=keyid" > "$work/ext"
openssl x509 -req -in "$work/csr.pem" -CA "$work/ca.pem" -CAkey "$work/ca.key" -CAcreateserial -days 2 \
  -extfile "$work/ext" -out "$work/cert.pem" 2>/dev/null
cat "$work/cert.pem" "$work/key.pem" > "$work/server.pem"
chmod 755 "$work"; chmod 644 "$work"/*.pem

# 127.0.0.1 is what an installation from before 1.3.0 has saved.
mkdir "$work/data"
echo '{"username":"1000000001","password":"made-up","server":"242","interval":2,"history_days":3,"traccar_url":"http://127.0.0.1:5055"}' > "$work/data/options.json"
sudo chown -R root:root "$work/data"; sudo chmod 600 "$work/data/options.json"

docker network create apps >/dev/null
docker run -d --name fake --network apps --network-alias 242.sinotrack.com --network-alias a0d7b954-traccar \
  -v "$PWD/fake_servers.py:/fake.py:ro" -v "$work/server.pem:/server.pem:ro" python:3.13-alpine python3 /fake.py /server.pem >/dev/null
sleep 3
docker run -d --name app --init --hostname ci-sinotrack-traccar --network apps -e TZ=America/New_York \
  --security-opt seccomp=unconfined --security-opt apparmor=$profile --tmpfs /dev/shm --oom-score-adj 200 \
  -v "$work/data:/data" -v "$work/ca.pem:/etc/ssl/certs/ca-certificates.crt:ro" app >/dev/null \
  && pass "container starts" || { fail "container starts"; finish; }

check "logs in over HTTPS" wait_for "Logged in to SinoTrack" 30
check "saved 127.0.0.1 address is switched" wait_for "Using http://a0d7b954-traccar:5055" 5
check "imports history" wait_for "History import finished" 90
check "sends a live position" wait_for "position from" 20
check "profile is enforced" sudo grep -q "^$profile (enforce)" "/proc/$(docker inspect -f '{{.State.Pid}}' app)/attr/current"
check "progress is saved" sudo test -s "$work/data/history-2.json"

docker stop -t 9 app >/dev/null
check "stops cleanly" [ "$(docker inspect -f '{{.State.ExitCode}}' app)" = 0 ]
before=$(received | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')
docker start app >/dev/null; sleep 12
received > "$work/received.json"
check "carries on after a restart" python3 - "$work/received.json" "$before" <<'PY'
import json, sys
got, before = json.load(open(sys.argv[1])), int(sys.argv[2])
sys.exit(not len(got) > before > 800)
PY
check "every point sent once, odometer never drops" python3 - "$work/received.json" <<'PY'
import json, sys
got = sorted((int(p["timestamp"]), int(p["odometer"])) for p in json.load(open(sys.argv[1])))
times, odometers = zip(*got)
sys.exit(not (len(set(times)) == len(times) and list(odometers) == sorted(odometers) and odometers[0] == 1))
PY
check "imports history only once" [ "$(docker logs app 2>&1 | grep -c '^Importing')" = 1 ]
check "nothing the app needs was denied" [ -z "$(denied)" ]

while read -r line; do results+=("$line"); done < <(docker exec -i app python3 - < probes.py)
check "refusals show up in the system log" [ -n "$(denied)" ]
finish
