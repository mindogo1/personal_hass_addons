#!/bin/sh
# Apply the app's options, then start the official ByteStash image. Its data is in /data/snippets.
set -eu

ALLOW_NEW_ACCOUNTS=$(node -p 'JSON.parse(fs.readFileSync("/data/options.json")).allow_new_accounts === true')
export ALLOW_NEW_ACCOUNTS

echo "[bytestash-app] Starting ByteStash, new accounts allowed: $ALLOW_NEW_ACCOUNTS"
exec node src/app.js
