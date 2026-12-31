# The app as it was up to version 2.2.1, to test that its data survives the update.
# ---------- BUILD STAGE ----------
FROM node:20-alpine AS builder

WORKDIR /app

# Build deps
RUN apk add --no-cache git python3 make g++

# Use pnpm (Tracktor uses it)
RUN npm install -g pnpm

# Get source
# The newest development code an installation could have been built from
RUN git clone https://github.com/javedh-dev/tracktor.git . && git checkout -q bd463b0

# Install + build
RUN pnpm install --no-frozen-lockfile \
 && pnpm build \
 && pnpm prune --prod

# ---------- RUNTIME STAGE ----------
FROM ghcr.io/hassio-addons/base:14.0.2

ENV NODE_ENV=production

WORKDIR /opt/tracktor

# Only runtime deps
RUN apk add --no-cache nodejs

# Copy built app
COPY --from=builder /app /opt/tracktor

# Copy run script
COPY run.sh /run.sh
RUN chmod +x /run.sh

CMD ["/run.sh"]