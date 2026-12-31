#!/bin/bash
# Apply the app's options, then start Pi-hole the way its official image does.
set -euo pipefail

data=/data/pihole
option() { jq -r "$1" /data/options.json; }
say() { echo "[pihole-app] $*"; }

# Pi-hole's settings, lists and statistics live in the app's own storage, where earlier versions kept them.
for name in pihole dnsmasq.d; do
  mkdir -p "$data/etc-$name"
  if [ ! -L "/etc/$name" ]; then
    if [ -d "/etc/$name" ]; then cp -an "/etc/$name/." "$data/etc-$name/"; rm -r "/etc/$name"; fi
    ln -s "$data/etc-$name" "/etc/$name"
  fi
done
chmod o+x /data "$data"  # Pi-hole runs as its own user, not as root

# Requests reach the app through Docker, so to Pi-hole they don't come from its own network.
if [ ! -e /etc/pihole/pihole.toml ]; then
  say "New installation: answering devices on your whole network"
  pihole-FTL --config dns.listeningMode ALL > /dev/null
fi

# An option that is left empty stays as it is set on Pi-hole's own web page.
password=$(option '.password // empty')
if [ -n "$password" ]; then
  say "Using the password from the app's configuration"
  export FTLCONF_webserver_api_password=$password
fi

servers=()
while read -r server; do
  if [[ $server =~ ^[0-9A-Fa-f.:]+(#[0-9]+)?$ ]]; then servers+=("$server"); else say "Skipping DNS server '$server': not an IP address"; fi
done < <(option '.dns_servers // [] | .[] | select(. != null and . != "")')
if [ ${#servers[@]} -gt 0 ]; then
  FTLCONF_dns_upstreams=$(IFS=';'; echo "${servers[*]}")
  export FTLCONF_dns_upstreams
  say "Using the DNS servers from the app's configuration: ${servers[*]}"
fi

# "*.example=192.168.0.10" answers for example and everything below it.
wildcards=/etc/dnsmasq.d/99-wildcards.conf
: > "$wildcards"
line=$(mktemp)
while read -r entry; do
  if [[ $entry =~ ^(\*?\.)?([A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)*)[[:space:]]*=[[:space:]]*([0-9.]+|[0-9A-Fa-f:.]*:[0-9A-Fa-f:.]*)$ ]] \
    && echo "address=/${BASH_REMATCH[2]}/${BASH_REMATCH[4]}" > "$line" && pihole-FTL dnsmasq-test-file "$line" > /dev/null 2>&1; then
    cat "$line" >> "$wildcards"
  else
    say "Skipping wildcard '$entry': write it like *.example=192.168.0.10"
  fi
done < <(option '.WILDCARDS // [] | .[] | select(. != null and . != "")')
rm "$line"
if [ -s "$wildcards" ]; then
  export FTLCONF_misc_etc_dnsmasq_d=true
  say "Wildcards in use: $(wc -l < "$wildcards")"
fi

exec start.sh
