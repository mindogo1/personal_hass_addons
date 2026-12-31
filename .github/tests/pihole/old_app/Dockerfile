# The app as it was up to v6.7, to test that its settings survive the update.
FROM pihole/pihole:2026.12.0

# Wrapper to set up HA persistence and env, then chain to upstream init
COPY run.sh /run.sh
RUN set -eux; \
    (sed -i '1s/^\xEF\xBB\xBF//' /run.sh || true); \
    (sed -i 's/\r$//' /run.sh || true); \
    chmod 0755 /run.sh

ENTRYPOINT ["/bin/bash", "/run.sh"]
