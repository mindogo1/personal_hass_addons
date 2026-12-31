# TitleCardMaker's image has no numbered tags yet, so the digest fixes the exact release.
# The updater keeps it in step with "version" in config.yaml.
FROM ghcr.io/titlecardmaker/titlecardmaker:latest@sha256:a3327ca6281c47229b6a14ac415a1fa42513e1f2d6477cac48e858ae0ed23761

# Run as the image's own user. In its program folder, TitleCardMaker only writes card previews, downloaded card types
# and temporary pictures, so those folders are all this user gets there. The start script would hand over the whole
# folder at every start. Python would also try to save prepared copies of its files there.
ENV PUID=314 PGID=314 PYTHONDONTWRITEBYTECODE=1
RUN cd /tcm && set -- frontend/public/preview backend/app/cards/.objects backend/app/interfaces/.objects backend/app/magick/.objects \
  && mkdir -p "$@" \
  && chown -R 314:314 "$@" \
  && sed -i 's|^\( *chown -R titlecardmaker:titlecardmaker\) /tcm /config|\1 /config|' /tcm/backend/start.sh
