#!/bin/sh
set -eu
: "${COMMERCE_REALM:?}" "${COMMERCE_KEYS:?}" "${COMMERCE_PROJECT:?}" "${BACKUP_DIR:?}" "${BACKUP_KEY:?}"
stamp=$(date -u +%Y%m%dT%H%M%SZ)
docker compose -p "$COMMERCE_PROJECT" -f compose.yaml run --rm -T --no-deps \
    -v "$BACKUP_DIR:/snapshots" -v "$BACKUP_KEY:/run/wrapping:ro" \
    --entrypoint python api -m backend.backup backup --realm "$COMMERCE_REALM" \
    --key /run/wrapping --archive "/snapshots/$COMMERCE_REALM-$stamp.enc"
