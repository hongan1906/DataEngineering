# Course 7 — DBA cheat sheet (MySQL, PostgreSQL, Db2)

## Users, roles, privileges
```sql
-- MySQL
CREATE USER 'analyst'@'%' IDENTIFIED BY 'S3cret!';
GRANT SELECT ON sales.* TO 'analyst'@'%';
CREATE ROLE reporting; GRANT SELECT ON sales.* TO reporting; GRANT reporting TO 'analyst'@'%';
SHOW GRANTS FOR 'analyst'@'%';
REVOKE SELECT ON sales.* FROM 'analyst'@'%';
DROP USER 'analyst'@'%';

-- PostgreSQL
CREATE ROLE backup_operator;
CREATE USER analyst WITH PASSWORD 'S3cret!';
GRANT CONNECT ON DATABASE books TO analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analyst;
GRANT backup_operator TO analyst;
\du                                  -- list roles

-- Db2
GRANT SELECT ON TABLE sales.orders TO USER analyst;
```

## Backup and restore
```bash
# MySQL logical backup / restore
mysqldump -u root -p sales > sales_backup.sql
mysqldump -u root -p --all-databases > all.sql
mysql -u root -p sales < sales_backup.sql

# MySQL point-in-time: replay binary log
mysqlbinlog --stop-datetime="2026-12-01 10:00:00" binlog.000003 | mysql -u root -p

# PostgreSQL
pg_dump -U postgres -d books -F t -f books.tar     # tar format
pg_restore -U postgres -d books_restore books.tar
pg_dump -U postgres books > books.sql;  psql -U postgres -d books_restore < books.sql
pg_dumpall -U postgres > cluster.sql

# Db2
db2 backup database sample to /backups
db2 restore database sample from /backups
```

## Monitoring
```sql
-- MySQL
SHOW PROCESSLIST;
SHOW STATUS LIKE 'Threads_connected';
SHOW VARIABLES LIKE 'slow_query_log%';
SET GLOBAL slow_query_log = 'ON';

-- PostgreSQL
SELECT pid, usename, state, query FROM pg_stat_activity;
SELECT relname, n_live_tup, n_dead_tup FROM pg_stat_user_tables;
SELECT pg_size_pretty(pg_database_size('books'));
```

## Optimization
```sql
EXPLAIN SELECT * FROM orders WHERE customer_id = 42;       -- read plan
EXPLAIN ANALYZE SELECT ...;                                 -- PostgreSQL: run + timing
CREATE INDEX idx_orders_customer ON orders (customer_id);
DROP INDEX idx_orders_customer;                             -- PostgreSQL
ALTER TABLE orders DROP INDEX idx_orders_customer;          -- MySQL
ANALYZE orders;                                             -- PostgreSQL statistics
VACUUM (VERBOSE, ANALYZE) orders;                           -- PostgreSQL cleanup
OPTIMIZE TABLE orders;                                      -- MySQL
```

## Storage engines and info schema (MySQL)
```sql
SHOW ENGINES;
SELECT table_name, engine, table_rows FROM information_schema.tables WHERE table_schema = 'sales';
ALTER TABLE t ENGINE = InnoDB;
```

## Automated backup script + cron
```bash
#!/usr/bin/env bash
set -euo pipefail
ts=$(date +%Y%m%d_%H%M)
dir=/backups/mysql
mkdir -p "$dir"
mysqldump --single-transaction -u backup -p"$MYSQL_PASSWORD" sales | gzip > "$dir/sales_$ts.sql.gz"
find "$dir" -name "*.sql.gz" -mtime +7 -delete         # keep 7 days
```
```text
0 3 * * * /home/an/mysql_backup.sh >> /var/log/mysql_backup.log 2>&1
```
