#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — PostgreSQL Backup Script
# Usage: DATABASE_URL=postgresql://... ./scripts/backup_db.sh [output_dir]

OUT_DIR="${1:-./backups}"
mkdir -p "$OUT_DIR"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT_FILE="$OUT_DIR/life_os_ai_${STAMP}.dump"

if [ -n "${DATABASE_URL:-}" ] && command -v pg_dump >/dev/null 2>&1; then
  pg_dump --format=custom --no-owner --no-acl "$DATABASE_URL" > "$OUT_FILE"
else
  CONTAINER="${POSTGRES_CONTAINER:-life_os_ai-postgres-1}"
  DB_USER="${POSTGRES_USER:-postgres}"
  DB_NAME="${POSTGRES_DB:-life_os_ai}"
  docker exec -i "$CONTAINER" pg_dump -U "$DB_USER" -d "$DB_NAME" --format=custom --no-owner --no-acl > "$OUT_FILE"
fi

chmod 600 "$OUT_FILE"
echo "Backup created: $OUT_FILE ($(du -h "$OUT_FILE" | cut -f1))"
