#!/usr/bin/env bash
# Backs up the database and all uploaded photos; keeps the last 14 days.
#   ./backup.sh                    (run it daily from cron, e.g.:)
#   15 2 * * *  cd /opt/fieldaudit/deploy && ./backup.sh >> backup.log 2>&1
set -euo pipefail
cd "$(dirname "$0")"
DEST="${BACKUP_DIR:-$PWD/backups}"
PROJECT="${COMPOSE_PROJECT_NAME:-fieldaudit}"
STAMP="$(date +%Y%m%d-%H%M)"
mkdir -p "$DEST"

# 1. Database: a consistent snapshot while the app keeps running.
docker compose exec -T db pg_dump -U fieldaudit -d fieldaudit --format=custom > "$DEST/db-$STAMP.dump"

# 2. Photos and signatures (the server image has no tools, so use alpine).
docker run --rm -v "${PROJECT}_storage:/data:ro" -v "$DEST:/backup" alpine \
  tar czf "/backup/storage-$STAMP.tar.gz" -C /data .

# 3. Forget backups older than 14 days.
find "$DEST" -name 'db-*.dump' -mtime +14 -delete
find "$DEST" -name 'storage-*.tar.gz' -mtime +14 -delete
echo "Backup done: $DEST/db-$STAMP.dump and storage-$STAMP.tar.gz"
