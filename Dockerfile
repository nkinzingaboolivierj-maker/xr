# XR: Node.js 22 + bundled API/web app, no npm dependencies.
FROM node:22-alpine

RUN apk add --no-cache su-exec patch unzip \
 && addgroup -S xr \
 && adduser -S xr -G xr

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    XR_DB_FILE=/data/xr.db \
    XR_BACKUP_DIR=/data/backups \
    NODE_OPTIONS=--disable-warning=ExperimentalWarning

WORKDIR /app
COPY package.json ./
COPY src ./src
COPY public ./public
COPY scripts ./scripts
COPY tests ./tests

# Install the Gatsibo extension at image-build time from the verified bundle
# stored as ordered base64 segments. The app's database migrations then run
# normally at first startup against this project's dedicated /data volume.
RUN set -eux; \
    cat scripts/factory-portal-patch.part1 \
        scripts/factory-portal-patch.part2 \
        scripts/factory-portal-patch.part3 \
        scripts/factory-portal-patch.part4 \
        scripts/factory-portal-patch.part5 \
        scripts/factory-portal-patch.part6 \
        scripts/factory-portal-patch.part7 \
        scripts/factory-portal-patch.part8 \
        scripts/factory-portal-patch.part9 \
      | base64 -d > /tmp/gatsibo-factory-portal.zip; \
    mkdir -p /tmp/gatsibo-factory-portal docs/factory; \
    unzip -q /tmp/gatsibo-factory-portal.zip -d /tmp/gatsibo-factory-portal; \
    cp -R /tmp/gatsibo-factory-portal/src/. src/; \
    cp -R /tmp/gatsibo-factory-portal/public/. public/; \
    cp -R /tmp/gatsibo-factory-portal/scripts/. scripts/; \
    cp -R /tmp/gatsibo-factory-portal/tests/. tests/; \
    cp -R /tmp/gatsibo-factory-portal/docs/factory/. docs/factory/; \
    cp /tmp/gatsibo-factory-portal/README_FACTORY_PATCH.md ./README_FACTORY_PATCH.md; \
    patch --batch --forward -p1 < /tmp/gatsibo-factory-portal/factory-portal-integration.patch; \
    rm -rf /tmp/gatsibo-factory-portal /tmp/gatsibo-factory-portal.zip

# Railway mounts volumes as root; the entrypoint re-owns /data before
# dropping privileges to the unprivileged XR process.
RUN mkdir -p /data/backups \
 && chown -R xr:xr /data

EXPOSE 3000
ENTRYPOINT ["sh", "./scripts/railway-entrypoint.sh"]
CMD ["node", "src/server.js"]
