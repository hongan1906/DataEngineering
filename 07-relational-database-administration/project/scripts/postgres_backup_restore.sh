#!/usr/bin/env bash
# PostgreSQL backup + restore check: dump a database, restore it into a new one, compare row counts.
# Connection comes from PGHOST / PGPORT / PGUSER / PGPASSWORD.
set -euo pipefail
DB=${1:-books_ops}
RESTORE_DB="${DB}_restore"
BACKUP_DIR=${BACKUP_DIR:-$HOME/backups/postgres}
mkdir -p "$BACKUP_DIR"
file="$BACKUP_DIR/${DB}_$(date +%Y%m%d_%H%M%S).dump"

pg_dump -d "$DB" -F c -f "$file"                        # custom format: compressed, selective restore
echo "dumped $DB -> $file"

dropdb --if-exists "$RESTORE_DB"
createdb "$RESTORE_DB"
pg_restore -d "$RESTORE_DB" --no-owner "$file"

src=$(psql -d "$DB" -Atc "SELECT COUNT(*) FROM book")
dst=$(psql -d "$RESTORE_DB" -Atc "SELECT COUNT(*) FROM book")
[[ "$src" == "$dst" ]] && echo "restore verified: book has $dst rows in both" || { echo "MISMATCH $src vs $dst"; exit 1; }
