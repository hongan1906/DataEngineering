# Course 1 — Introduction to Data Engineering: theory review

## 1. What a data engineer does
- **Data engineering** = building and running the systems that collect raw data, move it, clean it and store it so others can use it.
- The data engineer serves the **data consumers**: data analysts (reports, dashboards), data scientists (models), BI analysts, business users and applications.
- Typical work: design data stores, build pipelines (ETL/ELT), make sure data is **available, accurate, secure and on time**.

| Role | Main question they answer | Main tools |
|---|---|---|
| Data engineer | Is the right data in the right place, in the right shape? | SQL, Python, Bash, Airflow, Spark, databases |
| Data analyst | What happened? | SQL, Excel, BI tools |
| Data scientist | What will happen / why? | Python, statistics, ML |
| BI analyst | How is the business doing vs. targets? | Dashboards, KPIs |

## 2. The data ecosystem
- **Data sources**: relational databases, APIs, web scraping, flat files (CSV, TSV, fixed-width), XML/JSON, sensors/IoT, logs, social media, data exchanges.
- **Data formats**
  - *Structured*: fixed schema, rows/columns (SQL tables, spreadsheets).
  - *Semi-structured*: some organisation, no rigid schema (JSON, XML, email).
  - *Unstructured*: no schema (images, video, free text, PDFs).
- **Languages**: query languages (SQL), programming languages (Python, Java, Scala, R), shell/scripting (Bash, PowerShell).

## 3. Data repositories
| Repository | Purpose | Notes |
|---|---|---|
| **RDBMS (OLTP)** | Day-to-day transactions | Many small reads/writes, normalized, ACID |
| **NoSQL** | Flexible schema, scale-out | Key-value, document, column-family, graph |
| **Data warehouse (OLAP)** | Analysis & reporting | Integrated, cleaned, historical, star/snowflake schemas |
| **Data mart** | Subset of a warehouse for one department | Faster, focused |
| **Data lake** | Store raw data of any type at low cost | Schema-on-read; risk of becoming a "data swamp" |
| **Lakehouse** | Lake storage + warehouse features | e.g. Delta Lake, Iceberg |

**OLTP vs OLAP**: OLTP = run the business (insert an order). OLAP = understand the business (sales per quarter per country).

## 4. Data integration and pipelines
- **ETL**: Extract → Transform → Load. Transform before loading; good when the target needs clean, structured data (classic warehouse).
- **ELT**: Extract → Load → Transform. Load raw first, transform inside the target (cloud warehouse/lake). More flexible, keeps raw data.
- **Data pipeline**: any automated flow that moves data from A to B. Can be **batch** (scheduled, e.g. nightly) or **streaming** (continuous, e.g. Kafka).
- Pipeline properties: latency, throughput, reliability, monitoring, idempotency (safe to re-run).

## 5. Big data
- The **5 Vs**: Volume, Velocity, Variety, Veracity (trustworthiness), Value.
- Tools: **Hadoop** (HDFS storage + MapReduce), **Hive** (SQL on Hadoop), **Spark** (in-memory distributed processing).

## 6. Data platform architecture (layers)
1. **Ingestion / collection** — get data in (connectors, APIs, streaming).
2. **Storage & integration** — databases, warehouses, lakes.
3. **Processing** — transform, validate, aggregate.
4. **Analysis & UI** — BI, dashboards, notebooks, APIs.
5. **Pipeline / orchestration** — Airflow, schedulers spanning all layers.

## 7. Choosing a data store — questions to ask
- What type of data (structured or not)? Volume and growth? Read- or write-heavy?
- Need for transactions/consistency (ACID) vs availability and scale (BASE)?
- Latency requirements? Security and compliance (GDPR)? Cost?

## 8. Data quality, security and governance
- **Data quality dimensions**: accuracy, completeness, consistency, timeliness, validity, uniqueness.
- **Data governance**: who owns data, who may access it, how long it is kept.
- **Security**: CIA triad — **C**onfidentiality, **I**ntegrity, **A**vailability. Encryption at rest/in transit, access control (least privilege), auditing.
- **GDPR** (EU): personal data needs a lawful basis, minimisation, right to be forgotten.

## 9. DataOps and the data lifecycle
- Lifecycle: collect → store → process → analyse → share → archive/delete.
- **DataOps**: apply DevOps ideas (version control, testing, CI/CD, monitoring) to data pipelines.

## Interview questions
1. **ETL vs ELT?** ETL transforms before loading (structured target); ELT loads raw then transforms inside a scalable target, keeping the raw data.
2. **Data warehouse vs data lake?** Warehouse = cleaned, structured, schema-on-write for reporting. Lake = raw, any format, schema-on-read, cheap storage.
3. **OLTP vs OLAP?** OLTP handles many small transactions; OLAP handles large analytical queries over history.
4. **What makes a pipeline reliable?** Idempotent steps, retries, monitoring/alerting, data-quality checks, clear ownership.
5. **Structured vs semi-structured data — examples?** SQL table vs JSON/XML.
