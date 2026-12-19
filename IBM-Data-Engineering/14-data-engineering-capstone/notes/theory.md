# Course 14 — Data Engineering Capstone Project: theory review

The capstone uses everything from courses 4–13 in one scenario. This page summarises the design decisions; the code is in `../project/`.

## 1. Scenario
**SoftCart**, a fictional global e-commerce company, needs a data platform: sales transactions in **MySQL**, product catalog in **MongoDB**, a **PostgreSQL** data warehouse, BI dashboards, ETL pipelines, and Spark analytics/ML.

## 2. Architecture and why each piece
| Layer | Technology | Why this one |
|---|---|---|
| OLTP (sales) | MySQL | Many small writes, transactions, indexed by timestamp |
| Catalog | MongoDB | Products have different attributes (laptop vs phone) → flexible documents |
| Staging warehouse | MySQL / Db2 | Receives daily data before the production DW |
| Production warehouse | PostgreSQL | Star schema for reporting, OLAP SQL |
| Reporting | Cognos / Looker Studio | Dashboards for management |
| ETL | Python (DB-API) | Incremental sync staging → production |
| Orchestration | Airflow | Daily web-log pipeline, retries, monitoring |
| Big data / ML | Spark + SparkML | Search-term analysis, sales forecast |

## 3. Module-by-module lessons
1. **OLTP database** — design the `sales_data` table, bulk load, **index the timestamp** (reports filter by date), automate backups with `mysqldump` in a shell script.
2. **NoSQL catalog** — `mongoimport` JSON, index on `type`, aggregation (average screen size), `mongoexport` selected fields to CSV for the warehouse.
3. **Data warehouse** — ERD design: `softcartDimDate`, `DimCategory`, `DimItem`, `DimCountry`, `FactSales`. **Grain = one row per order**. Then reporting with `GROUPING SETS`, `ROLLUP`, `CUBE` and a materialized view (`total_sales_per_country`).
4. **Dashboard** — monthly trend, category split, quarterly mobile sales.
5. **ETL & pipelines** —
   - Python **incremental load**: read the warehouse's `MAX(rowid)` (**high-water mark**), fetch only newer rows from staging, insert in one transaction → **idempotent**.
   - Airflow DAG `process_web_log`: extract IP addresses → filter one IP → archive as `weblog.tar`.
6. **Big data & ML** — PySpark on 10,000 search terms (count, top 5), load a pretrained **SparkML linear regression** model and predict 2023 sales.

## 4. Cross-cutting principles learned
- **Right tool per workload** (polyglot persistence).
- **Grain first** in dimensional modelling.
- **Incremental + idempotent** pipelines are cheaper and safe to re-run.
- **Orchestration** gives scheduling, retries, logs and visibility that cron lacks.
- **Secrets outside code** (`.env`, environment variables).
- **Reproducibility**: Docker Compose replaces the throwaway cloud lab.

## 5. What I would do in a real company
- Change data capture (CDC, e.g. Debezium) instead of `MAX(rowid)` to also catch updates/deletes.
- dbt for warehouse transformations with tests and documentation.
- Data-quality checks (row counts, null checks) as pipeline tasks.
- Monitoring/alerting and CI for DAGs.

## Interview questions (capstone-based)
1. **Walk me through the SoftCart architecture.** Sources → pipelines → warehouse → BI/ML (section 2).
2. **Why MongoDB for the catalog and not MySQL?** Heterogeneous attributes; no schema migration for each new product type.
3. **How does your incremental ETL avoid duplicates?** High-water mark per run + primary key on `rowid` + single transaction.
4. **What would break with `MAX(rowid)` incremental loads?** Updates and deletes in the source are missed; late-arriving rows with lower IDs.
5. **What is the grain of your fact table and why?** One row per order — matches the reporting questions (sales by date/country/category).
