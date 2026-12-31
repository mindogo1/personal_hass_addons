# TitleCardMaker's image has no numbered tags yet, so the digest fixes the exact release.
# The updater keeps it in step with "version" in config.yaml.
FROM ghcr.io/titlecardmaker/titlecardmaker:latest@sha256:a3327ca6281c47229b6a14ac415a1fa42513e1f2d6477cac48e858ae0ed23761

# Run as the image's own user. Card previews are the only thing TitleCardMaker writes in its program folder.
ENV PUID=314 PGID=314
RUN mkdir -p /tcm/frontend/public/preview && chown -R 314:314 /tcm/frontend/public/preview
