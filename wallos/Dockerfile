FROM bellamy/wallos:6.2.1

# Home Assistant's folder for this app is Wallos's "db" folder, so keep the logos in there too.
# Nothing in that folder may be opened from the web by its own address.
# The start script would also hand over all of Wallos to the web user at every start. The image already did.
RUN set -eux; \
  cd /var/www/html; \
  ln -s ../../db/logos images/uploads/logos; \
  sed -i -e 's/\r$//' -e 's|^\( *\)location ~ \\\.db\$ {$|\1location ^~ /db/ {\n\1    return 403;\n\1}\n\n&|' /etc/nginx/nginx.conf; \
  grep -q '^ *location ^~ /db/ {$' /etc/nginx/nginx.conf; \
  sed -i -e '/^groupmod /d' -e '/^usermod /d' -e '/^chown -R www-data:www-data \/var\/www\/html$/d' startup.sh; \
  if grep -qE '^(groupmod|usermod) |/var/www/html$' startup.sh; then exit 1; fi; \
  ln -sf /dev/stderr /var/log/nginx/error.log; \
  ln -sf /dev/null /var/log/nginx/access.log

COPY run.sh /run.sh
CMD ["/bin/sh", "/run.sh"]
