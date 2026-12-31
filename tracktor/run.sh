#!/bin/sh
# Start the official Tracktor image with its data in the same place this app has always used.
set -eu

data=/data/tracktor
export DB_PATH="$data/tracktor.db"
export UPLOADS_DIR="$data/uploads"
export LOG_DIR=/tmp/logs  # everything is in the app's log too, so keep it out of backups
mkdir -p "$UPLOADS_DIR" "$LOG_DIR"

# Tracktor encrypts notification passwords with this key, so it has to stay the same.
secret="$data/app_secret"
if [ ! -s "$secret" ]; then
  if [ -s "$DB_PATH" ]; then
    echo "[tracktor-app] Copying the database to $DB_PATH.before-official-image"
    cp -p "$DB_PATH" "$DB_PATH.before-official-image"
  fi
  (umask 077; node -e 'process.stdout.write(require("crypto").randomBytes(32).toString("hex"))' > "$secret.tmp")
  mv "$secret.tmp" "$secret"
fi
APP_SECRET=$(cat "$secret")
export APP_SECRET

BODY_SIZE_LIMIT=$(node -p 'JSON.parse(fs.readFileSync("/data/options.json")).body_size_limit || "50M"')
export BODY_SIZE_LIMIT

echo "[tracktor-app] Starting Tracktor"
exec node build
