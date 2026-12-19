#!/usr/bin/env bash
# Daily logical backup of a MySQL database with 7-day retention.
# Credentials come from the environment (or ~/.my.cnf) — never hard-coded.
# cron:  0 2 * * * /home/an/scripts/mysql_backup.sh >> /var/log/mysql_backup.log 2>&1
set -euo pipefail
DB=${DB:-sales_ops}
BACKUP_DIR=${BACKUP_DIR:-$HOME/backups/mysql}
KEEP_DAYS=${KEEP_DAYS:-7}
: "${MYSQL_PWD:?Set MYSQL_PWD (or use ~/.my.cnf)}"

mkdir -p "$BACKUP_DIR"
file="$BACKUP_DIR/${DB}_$(date +%Y%m%d_%H%M%S).sql.gz"
mysqldump --user="${MYSQL_USER:-root}" --single-transaction --routines --triggers "$DB" | gzip > "$file"
echo "$(date '+%F %T') backup written: $file ($(du -h "$file" | cut -f1))"
find "$BACKUP_DIR" -name "${DB}_*.sql.gz" -mtime +"$KEEP_DAYS" -print -delete
# Restore:  gunzip < file.sql.gz | mysql -u root -p sales_ops
