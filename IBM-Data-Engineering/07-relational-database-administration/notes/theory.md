# Course 7 — Relational Database Administration (DBA): theory review

## 1. The DBA role
- Keep databases **available, secure, performant and recoverable**.
- Tasks: installation and configuration, capacity planning, user/security management, backup and recovery, monitoring and tuning, automating maintenance.

## 2. Database lifecycle
1. **Requirements analysis** — who uses it, how much data, how fast.
2. **Design and planning** — logical/physical design, capacity, security.
3. **Implementation** — create objects, load data, grant access.
4. **Monitoring and maintenance** — performance, upgrades, backups.

## 3. Storage and objects
- **Instance** = running server software; it can host several **databases**.
- **Schema** = namespace inside a database for tables, views, indexes, functions.
- **Tablespace** = logical storage container mapping objects to physical files (Db2, PostgreSQL).
- Storage engines in MySQL: **InnoDB** (default; transactions, row locking, FKs) vs MyISAM (no transactions).
- **System catalog** = metadata tables about all objects (`information_schema`, `pg_catalog`, `SYSCAT`).

## 4. Configuration
- MySQL: `my.cnf`; PostgreSQL: `postgresql.conf` (settings) and `pg_hba.conf` (who may connect from where, which auth method).

## 5. Security
- **Authentication** (who you are: passwords, certificates) vs **authorization** (what you may do: privileges).
- **Principle of least privilege**: give only what is needed.
- **Roles** group privileges; users get roles.
- Encryption in transit (TLS) and at rest; auditing; separate admin and application accounts.

## 6. Backup and recovery
| Type | Meaning |
|---|---|
| **Logical** backup | SQL statements / data export (`mysqldump`, `pg_dump`) — portable, slower |
| **Physical** backup | Copy of data files — fast, same platform/version |
| **Full** | Everything |
| **Differential** | Changes since last full |
| **Incremental** | Changes since last backup of any type |
| **Hot / online** | DB stays available during backup |
| **Cold / offline** | DB stopped |
- **Point-in-time recovery (PITR)**: restore full backup, then replay transaction logs (MySQL binary log, PostgreSQL WAL) up to a moment.
- Define **RPO** (how much data loss is acceptable) and **RTO** (how long recovery may take). Test restores regularly.

## 7. Monitoring and performance
- Monitor: connections, query throughput, slow queries, locks/deadlocks, buffer cache hit ratio, disk space.
- Tools: MySQL Workbench/performance schema, `pg_stat_activity`, Db2 monitoring, slow-query log.
- **Optimization**: indexes, `EXPLAIN` to read the query plan, update statistics (`ANALYZE`), `VACUUM` in PostgreSQL to clean dead rows.

## 8. Indexes
- Speed up reads (`WHERE`, `JOIN`, `ORDER BY`), slow down writes, use space.
- B-tree is the default. Index columns used for filtering/joining with high selectivity. A primary key is indexed automatically.

## 9. Automation
- Shell scripts + **cron** for backups, reports, maintenance; keep backups rotated and off the server.

## Course project
Set up, test and optimise a **data platform** with **MySQL, PostgreSQL and Db2**: create databases and users, load data, configure security, take backups and restore them, monitor and optimise (indexes, `EXPLAIN`), and automate a backup with a shell script.

## Interview questions
1. **Logical vs physical backup?** Export of SQL/data vs copy of files.
2. **Full / differential / incremental?** See table; restore speed vs backup size trade-off.
3. **What are RPO and RTO?** Max acceptable data loss and downtime.
4. **How do you find a slow query's cause?** Slow-query log → `EXPLAIN` → missing index, bad join, stale statistics.
5. **Authentication vs authorization?** Identity check vs permission check.
