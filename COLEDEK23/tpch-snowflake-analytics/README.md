# TPC-H International Sales Analytics on Snowflake

End-to-end analytics system on the **TPC-H SF1** benchmark dataset (≈1 GB, 8 tables, 6M line items) built on **Snowflake**:
role-based access control, file loading through an internal stage, a **Medallion (Bronze → Silver → Gold)** pipeline automated with **Streams + Tasks (+ Snowpipe)**, data-quality checks, query optimization with **EXPLAIN / Query Profile**, and analytics with **Snowpark Python** and **SQL/Python UDFs**.

---

## 1. Project overview

| Requirement | Where |
|---|---|
| Roles & access control, stages, file formats, loading from files | `src/01_database_stage_roles.sql` |
| Medallion architecture, Streams (CDC), stored procedures, Task DAG, Snowpipe, incremental-load tests | `src/02_medallion_data_pipeline_automation.sql` |
| Data profiling, data quality checks, EXPLAIN / Query Profile / Query History, secure view | `src/03_data_quality_check.sql` |
| Snowpark Python: RFM segmentation, sales trend, Python UDF | `src/04_snowpark.py` |
| SQL & Python UDFs (customer tier, phone, email validation) + tests | `src/04_udfs.sql` |

### Architecture

```mermaid
flowchart TD
    F["📁 CSV files<br/>(orders, customer, lineitem, ...)"] -->|PUT / unload| S["🗄 Internal stage<br/>@TPCH_DATA_STAGE"]
    S -->|COPY INTO / Snowpipe| B["🟤 BRONZE – schema STAGING<br/>8 raw tables + _SOURCE_FILE, _LOADED_AT"]
    B -->|Streams: STR_ORDERS_BRONZE / STR_CUSTOMER_BRONZE / STR_LINEITEM_BRONZE| T1["🔄 Task DAG (every 5 min, only WHEN a stream has data)"]
    T1 -->|MERGE + dedup| SV["🥈 SILVER – schema ANALYTICS<br/>ORDERS_SILVER · CUSTOMER_SILVER · LINEITEM_SILVER"]
    SV -->|INSERT OVERWRITE aggregates| G["🥇 GOLD – schema REPORTS<br/>CUSTOMER_LTV · DAILY_SALES_SUMMARY<br/>CUSTOMER_RFM_SCORES · MONTHLY_SALES_TREND"]
    G --> R["📊 Reports / dashboards"]
    U["🧩 UDFS schema<br/>SQL + Python UDFs"] -.-> SV
    U -.-> G
```

**Task DAG** (schema `ANALYTICS`):

```
TASK_BRONZE_TO_SILVER_ORDERS  (root · SCHEDULE 5 MINUTE · WHEN any Bronze stream has data)
 ├── TASK_BRONZE_TO_SILVER_CUSTOMERS
 ├── TASK_BRONZE_TO_SILVER_LINEITEM
 ├── TASK_SILVER_TO_GOLD_DAILY_SALES      (after ORDERS)
 └── TASK_SILVER_TO_GOLD_CUSTOMER_LTV     (after ORDERS + CUSTOMERS)
```

### Design decisions

- **Schemas as layers**: `STAGING` = Bronze, `ANALYTICS` = Silver, `REPORTS` = Gold, `UDFS` = functions.
- **Audit columns in Bronze** (`_SOURCE_FILE` from `METADATA$FILENAME`, `_LOADED_AT`) give lineage to `ORDERS_SILVER.SOURCE_FILE / FIRST_LOADED_AT` and a deterministic "latest row wins" rule for deduplication.
- **Streams with `SHOW_INITIAL_ROWS = TRUE`**: the same stored procedures do the initial full load *and* every incremental load – no separate "first load" script.
- **Snowflake does not enforce primary keys**, so uniqueness in Silver comes from `MERGE` + `QUALIFY ROW_NUMBER() … = 1`. The test batch deliberately contains a duplicate order to prove it.
- **Gold uses `INSERT OVERWRITE`**: atomic full rebuild of small aggregates, always consistent with Silver.
- **Cost control**: XSMALL warehouse with 60 s auto-suspend; the root task only runs when a stream has data (`SYSTEM$STREAM_HAS_DATA`), otherwise the run is skipped.
- **Least privilege**: only `TPCH_DEVELOPER`/`TPCH_ADMIN` can read raw Bronze data; analysts see Silver + Gold; viewers see Gold only. Future grants make new objects readable automatically.

---

## 2. Setup

**Requirements:** a Snowflake account (a free trial works) with a user that has `ACCOUNTADMIN`.

### Roles

| Role | Inherits | Access |
|---|---|---|
| `TPCH_ADMIN` | DEVELOPER | owns the database & schemas, full control; rolls up to `SYSADMIN` |
| `TPCH_DEVELOPER` | ANALYST | reads raw data, loads files, creates tables / streams / tasks / procedures / UDFs |
| `TPCH_ANALYST` | VIEWER | `SELECT` on Silver (`ANALYTICS`) + Gold, `USAGE` on UDFs — **no** raw data |
| `TPCH_VIEWER` | – | `SELECT` on Gold (`REPORTS`) only |

### Getting the data files into the stage

`01_database_stage_roles.sql` supports two options:

- **Option A** – upload the provided CSV files with `PUT` (SnowSQL / Snowflake CLI) or through the Snowsight UI (*Stage → + Files*), one folder per table, e.g. `@TPCH_DATA_STAGE/orders/`. If your files have no header row, set `SKIP_HEADER = 0` in `FF_TPCH_CSV`.
- **Option B** – unload `SNOWFLAKE_SAMPLE_DATA.TPCH_SF1` into the stage as gzip CSV files (no download needed). This is what runs by default.

---

## 3. How to run

Run the SQL files **in order** in a Snowsight SQL worksheet (top to bottom):

| # | File | Runs as | Notes |
|---|---|---|---|
| 1 | `src/01_database_stage_roles.sql` | ACCOUNTADMIN → … → DEVELOPER | creates everything, loads ~8.6M rows |
| 2 | `src/02_medallion_data_pipeline_automation.sql` | TPCH_DEVELOPER | **run in two steps**: first everything up to section 2.6, then wait until TEST 4 shows all 5 tasks `SUCCEEDED`, then run from 2.6 to the end. Do not "Run all" in one go |
| 3 | `src/03_data_quality_check.sql` | TPCH_DEVELOPER | |
| 4 | `src/04_udfs.sql` | TPCH_DEVELOPER | |
| 5 | `src/04_snowpark.py` | TPCH_DEVELOPER | see below |

### Python (Snowpark)

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

export SNOWFLAKE_ACCOUNT="<orgname-accountname>"
export SNOWFLAKE_USER="<user>"
export SNOWFLAKE_PASSWORD="<password>"          # or: export SNOWFLAKE_AUTHENTICATOR=externalbrowser

python src/04_snowpark.py
```

Or open `04_snowpark.py` in a **Snowsight Workspace** and press *Run*: the script picks up the active session automatically (no password needed). In a legacy Python worksheet, set the handler to `main` and add the `matplotlib` package.

Outputs: `REPORTS.CUSTOMER_RFM_SCORES`, `REPORTS.MONTHLY_SALES_TREND`, `src/04_sales_trend.png`.

### When you're done

```sql
ALTER TASK TPCH_ANALYTICS_DB.ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS SUSPEND;
```

---

## 4. Key results

Measured on a Snowflake trial account (XSMALL warehouse), 18 Dec 2026. All numbers below come from the screenshots in [`src/screenshots/`](src/screenshots).

### Part 1 – Loading & access control
- All 8 Bronze tables match the source and the TPC-H SF1 size exactly: REGION 5, NATION 25, SUPPLIER 10,000, CUSTOMER 150,000, PART 200,000, PARTSUPP 800,000, ORDERS 1,500,000, LINEITEM 6,001,215 (status `OK` for every table).
- 4 project roles (`TPCH_ADMIN`, `TPCH_DEVELOPER`, `TPCH_ANALYST`, `TPCH_VIEWER`), owned by SECURITYADMIN, with a VIEWER → ANALYST → DEVELOPER → ADMIN hierarchy. Future grants give ANALYST read access to every new Silver table and view, and give VIEWER read access to Gold.

### Part 2 – Medallion pipeline
- The task DAG has 5 tasks: `TASK_BRONZE_TO_SILVER_ORDERS` (root) → `…_CUSTOMERS`, `…_LINEITEM`, `TASK_SILVER_TO_GOLD_DAILY_SALES`; `TASK_SILVER_TO_GOLD_CUSTOMER_LTV` runs after ORDERS and CUSTOMERS.
- **Initial load (06:21):** all 5 tasks `SUCCEEDED`; the 6M-row line-item MERGE took 11 s.
- **Incremental load (06:31):** after batch 001 was copied into Bronze, all 5 tasks `SUCCEEDED` again in under 10 s.
- **Cost control:** the scheduled runs at 06:26 and 06:32 were `SKIPPED`, because the `WHEN SYSTEM$STREAM_HAS_DATA` condition was false (no new data).
- **Result in Gold:** the 3 new customers (150001 Vietnam, 150002 Germany, 150003 France) and the updated customer #1 now appear in `CUSTOMER_LTV` with orders, spend and tier, all with `IS_ACTIVE = TRUE`.
- The data flow is shown in [`src/02_data_flow_diagram.png`](src/02_data_flow_diagram.png).

### Part 3 – Data quality & performance
- **21 data-quality checks: 20 PASS.** The only FAIL is the duplicate order that the test batch puts into Bronze on purpose. Silver has 0 duplicates, 0 NULL keys, 0 orphan records and 0 calculation errors, and Bronze, Silver and Gold reconcile (keys and revenue).

**Performance: revenue per region for 1995**

| Version | Elapsed (ms) | Compile (ms) | Execute (ms) | MB scanned |
|---|---|---|---|---|
| A – naive (raw tables, `SELECT *`, `YEAR()` filter) | 702 | 105 | 597 | 616.9 |
| B – optimized (Silver, needed columns, date range) | 428 | 342 | 86 | 1,027.7 |
| C – Gold aggregate | 204 | 189 | 15 | 0.0 |

- **B is 39 % faster than A overall, and about 7× faster in execution** (86 vs 597 ms). It needs 2 joins instead of 4 and reuses the pre-computed `L_NET_PRICE`.
- **B scans more bytes than A, though.** Snowflake's optimizer already drops the unused `l.*, o.*` columns from A. The Silver tables are wider and are written by `MERGE`, so they are not ordered by `O_ORDERDATE`, which limits partition pruning. Clustering `ORDERS_SILVER` / `LINEITEM_SILVER` on the order date would reduce B's scan.
- **The Gold layer (C) answers the same business question with almost no scan.** That is why dashboards should read from Gold.

### Part 4 – UDFs & Snowpark
- **`UDF_CUSTOMER_TIER`:** all 9 boundary tests are correct, and the UDF agrees with the stored Gold tier for all 150,003 customers (0 mismatches).
- **Phone validation:** 150,003 / 150,003 customer phones and 10,000 / 10,000 supplier phones have a valid format and match their nation code.
- **Email validation:** the SQL and Python UDFs give the same result on all 10 test values.
- **RFM segmentation (Snowpark):** 50,004 of 150,003 customers never ordered ("No Purchase", TPC-H design). Among the 99,999 buyers:

| Segment | Customers | Avg orders | Total spent (M) |
|---|---|---|---|
| Champions | 19,400 | 22.3 | 66,529.6 |
| Loyal Customers | 22,953 | 17.6 | 59,923.1 |
| At Risk | 17,646 | 17.7 | 47,156.0 |
| Hibernating | 22,354 | 8.4 | 28,421.2 |
| Promising | 10,879 | 9.4 | 15,483.6 |
| Need Attention | 6,767 | 9.1 | 9,318.1 |

Champions are 19.4 % of buyers but bring 29.3 % of revenue.

- **Sales trend:** yearly revenue is flat at 34.3–34.6 bn for 1992–1997 (≈227–229k orders a year). The best month is 1996-08 (2,988.6 M) and the worst is 1994-02 (2,604.6 M, the shortest month). 1998 has only 7 months of data.
- **The Snowpark Python UDF** reproduces `L_NET_PRICE` on 100,000 line items with 0 mismatches.

### Observations
- **Customer tiers:** the fixed thresholds from the assignment (VIP ≥ 500k) put about 99 % of buying customers in VIP, because an average TPC-H customer spends about 2.2 M. Thresholds based on spend percentiles would give a more useful split.
- **Shipping:** 63 % of line items arrive after the commit date, and the rate is the same for every ship mode, so ship mode does not explain lateness in this synthetic data.

### Screenshots

| File | Content |
|---|---|
| [`src/01_screenshot.png`](src/01_screenshot.png) | row counts, roles, future grants, database structure |
| [`src/02_screenshot.png`](src/02_screenshot.png) | task graph, task history, Gold rows after the incremental batch |
| [`src/02_data_flow_diagram.png`](src/02_data_flow_diagram.png) | data flow Files → Stage → Bronze → Silver → Gold |
| [`src/03_screenshot.png`](src/03_screenshot.png) | data-quality checks, A/B/C performance, Query Profile |
| [`src/04_screenshot.png`](src/04_screenshot.png) | UDF tests, RFM segments, sales trend + Python UDF check |

The individual screenshots are in [`src/screenshots/`](src/screenshots).

---

## 5. Bonus

A Power BI dashboard connected to the Gold tables `DAILY_SALES_SUMMARY`, `MONTHLY_SALES_TREND`, `CUSTOMER_LTV` and `CUSTOMER_RFM_SCORES`.

- [`bonus/visualizations.pdf`](bonus/visualizations.pdf) – PDF export of the dashboard
- [`bonus/tpch_analytics_project.pbix`](bonus/tpch_analytics_project.pbix) – Power BI Desktop file

| Page | Contents |
|---|---|
| Sales Overview | KPI cards (revenue, orders, avg order value, buyers), monthly revenue trend, revenue by year, YoY growth % |
| Customer Value | Customers by tier, spend by region and market segment, top customers by lifetime spend |
| RFM Segmentation | Customers and revenue by RFM segment, avg order frequency per segment, top customers with R/F/M scores |

Key observations:
- Revenue is flat at ~34bn per full year (1992–1997); 1998 is lower because TPC-H order dates end in August 1998.
- About one third of customers (~50K) have never placed an order ("No Purchase" / `STANDARD` tier).
- With the tier thresholds from the brief (VIP ≥ 500K), ~66% of customers are VIP, since average spend per customer is ~1.51M.
- Champions generate ~29% of total revenue.

---

## Project structure

```
tpch-snowflake-analytics/
├── README.md
├── requirements.txt
├── src/
│   ├── 01_database_stage_roles.sql
│   ├── 01_screenshot.png
│   ├── 02_medallion_data_pipeline_automation.sql
│   ├── 02_data_flow_diagram.png      (+ 02_data_flow.dot, Graphviz source)
│   ├── 02_screenshot.png
│   ├── 03_data_quality_check.sql
│   ├── 03_screenshot.png
│   ├── 04_snowpark.py
│   ├── 04_udfs.sql
│   ├── 04_screenshot.png
│   └── screenshots/                  (individual screenshots)
└── bonus/
    ├── visualizations.pdf            (Power BI dashboard export)
    └── tpch_analytics_project.pbix   (Power BI Desktop file)
```

## References

- [TPC-H sample data in Snowflake](https://docs.snowflake.com/en/user-guide/sample-data-tpch)
- [Snowpark Developer Guide for Python](https://docs.snowflake.com/en/developer-guide/snowpark/python/index)
- [Introduction to streams](https://docs.snowflake.com/en/user-guide/streams-intro) · [Introduction to tasks](https://docs.snowflake.com/en/user-guide/tasks-intro)
- [UDF overview](https://docs.snowflake.com/en/developer-guide/udf/udf-overview)
