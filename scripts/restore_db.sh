#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — PostgreSQL Restore Script
# Usage: ./scripts/restore_db.sh backups/life_os_ai_YYYYMMDDTHHMMSSZ.dump

BACKUP_FILE="${1:?Pass path to .dump backup file}"
if [ ! -f "$BACKUP_FILE" ]; then
  echo "Backup file not found: $BACKUP_FILE" >&2
  exit 1
fi

if [ -n "${DATABASE_URL:-}" ] && command -v pg_restore >/dev/null 2>&1; then
  pg_restore --clean --if-exists --no-owner --no-acl -d "$DATABASE_URL" "$BACKUP_FILE"
else
  CONTAINER="${POSTGRES_CONTAINER:-life_os_ai-postgres-1}"
  DB_USER="${POSTGRES_USER:-postgres}"
  DB_NAME="${POSTGRES_DB:-life_os_ai}"
  docker exec -i "$CONTAINER" pg_restore -U "$DB_USER" -d "$DB_NAME" --clean --if-exists --no-owner --no-acl < "$BACKUP_FILE"
fi

echo "Restore completed from: $BACKUP_FILE"
