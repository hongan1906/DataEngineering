#!/usr/bin/env bash
# IBM Db2 (CLP) equivalents of the same tasks — run as the instance owner (e.g. db2inst1).
set -euo pipefail
DB=${DB:-SAMPLE}
BACKUP_DIR=${BACKUP_DIR:-/home/db2inst1/backups}

db2 connect to "$DB"
db2 "GRANT SELECT ON TABLE DB2INST1.EMPLOYEE TO USER ANALYST"     # authorization
db2 "CREATE INDEX IDX_EMP_DEPT ON DB2INST1.EMPLOYEE (WORKDEPT)"     # optimisation
db2 "RUNSTATS ON TABLE DB2INST1.EMPLOYEE AND INDEXES ALL"           # refresh statistics
db2 connect reset

mkdir -p "$BACKUP_DIR"
db2 backup database "$DB" to "$BACKUP_DIR" compress                  # offline full backup
db2 list history backup all for "$DB" | tail -20
# Restore:  db2 restore database $DB from $BACKUP_DIR taken at <timestamp> replace existing
