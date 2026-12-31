#!/bin/sh
# The image's logo folder is a link to this one, which has to exist before Wallos starts.
mkdir -p /var/www/html/db/logos || exit 1
exec /var/www/html/startup.sh
