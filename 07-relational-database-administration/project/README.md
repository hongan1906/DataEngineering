# Database Administration: MySQL, PostgreSQL and Db2

Final project for *Relational Database Administration (DBA)*, IBM / Coursera.

> **Note:** I rebuilt these scripts after finishing the course, because the lab environment wasn't saved. They cover the same DBA tasks as the final project, but they are not the files I submitted (graded 80%, AI-graded option). The PostgreSQL scripts are tested end to end; the MySQL and Db2 files are syntax-checked only, since I had no MySQL or Db2 server.

## Tasks covered

| Task | MySQL | PostgreSQL | Db2 |
|---|---|---|---|
| Create database / tables, check storage engine and size | [`mysql/01`](mysql/01_setup_and_users.sql) | [`postgresql/01`](postgresql/01_setup_and_users.sql) | — |
| Roles and users with least privilege | `sales_reader` / `sales_writer` roles | `read_only`, `backup_admin` roles + `analyst` login | `GRANT ... TO USER` in [`db2/db2_admin.sh`](db2/db2_admin.sh) |
| Monitoring | `SHOW PROCESSLIST`, status counters, slow-query log | `pg_stat_activity`, `pg_stat_user_tables`, DB size | `list history` |
| Optimisation | `EXPLAIN` before/after an index, `OPTIMIZE`/`ANALYZE TABLE` | `EXPLAIN` before/after an index, `ANALYZE`, `VACUUM` | `CREATE INDEX`, `RUNSTATS` |
| Backup | [`scripts/mysql_backup.sh`](scripts/mysql_backup.sh) — gzip dump, 7-day retention, cron-ready | [`scripts/postgres_backup_restore.sh`](scripts/postgres_backup_restore.sh) — `pg_dump -F c` | `db2 backup database ... compress` |
| Restore + verify | restore command in the script | restores into a new database and compares row counts | restore command in the script |

## Run (PostgreSQL)
```bash
export PGHOST=localhost PGUSER=postgres PGPASSWORD=...
psql -d postgres  -f postgresql/01_setup_and_users.sql
psql -d books_ops -f postgresql/02_monitor_optimize.sql
bash scripts/postgres_backup_restore.sh books_ops
```
Tested output (PostgreSQL 16):
```
Seq Scan on book ...                         <- before the index
Index Scan using idx_book_author on book ... <- after the index
restore verified: book has 3 rows in both
```

## Automate the MySQL backup
```text
0 2 * * * MYSQL_PWD=... /home/an/scripts/mysql_backup.sh >> /var/log/mysql_backup.log 2>&1
```
Better: put the credentials in `~/.my.cnf` (permissions 600) instead of the crontab.

## What I learned
- A backup only counts once you've tested the restore, so the script restores the dump and checks it.
- Give privileges to roles, then roles to users. Removing someone's access is then one `REVOKE`.
- `EXPLAIN` before and after shows whether an index is actually used. On tiny tables the planner often prefers a sequential scan anyway.
