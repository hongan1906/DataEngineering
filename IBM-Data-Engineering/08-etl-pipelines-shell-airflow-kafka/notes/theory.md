# Course 8 — ETL and Data Pipelines with Shell, Airflow and Kafka: theory review

## 1. ETL vs ELT
| | ETL | ELT |
|---|---|---|
| Order | Extract → Transform → Load | Extract → Load → Transform |
| Transform runs | In a staging/processing layer | Inside the target (cloud DW, lake) |
| Raw data | Usually discarded | Kept → can re-transform later |
| Fits | Structured, on-prem warehouses | Big data, flexible analytics, cloud |

- ELT is growing because cloud storage is cheap and compute scales, and analysts want access to raw data.

## 2. ETL techniques
- **Extract**: full vs **incremental** (only new/changed rows — high-water mark, timestamps, change data capture), from DBs, APIs, files, scraping.
- **Transform**: cleaning, type conversion, deduplication, filtering, joining, aggregating, standardising formats, data quality checks.
- **Load**: full refresh vs incremental (append / upsert); bulk loading; **batch** vs **stream**; load verification (row counts).
- **Staging area**: intermediate place to land raw data before transforming.

## 3. Data pipelines
- **Batch pipeline**: runs on a schedule over a chunk of data (hourly/daily).
- **Streaming pipeline**: processes each event as it arrives (seconds or less).
- **Micro-batch**: small batches very often (Spark Structured Streaming).
- Performance terms: **latency** (time for one record to go through), **throughput** (records per second).
- **Bottleneck**: the slowest stage limits the whole pipeline — parallelise it or add I/O buffers.
- Monitor: run time, failures, data volumes, freshness.

## 4. Shell-based ETL
- Use `cut`, `tr`, `paste`, `grep`, `awk` for transforms; `psql \copy` to load.
- Schedule with **cron**. Simple, but no retries, dependencies or UI → hence Airflow.

## 5. Apache Airflow
- Open-source platform to **author, schedule and monitor** workflows as code (Python).
- **DAG** (Directed Acyclic Graph): tasks + dependencies, no cycles.
- **Task** = one unit of work, created from an **operator** (`BashOperator`, `PythonOperator`, `EmailOperator`, sensors).
- **Architecture**: **scheduler** (decides what runs), **executor** (how/where it runs), **workers**, **metadata database** (state), **web server/UI**, DAG folder.
- Task lifecycle states: scheduled → queued → running → success / failed / up_for_retry / skipped.
- DAG file parts: imports → `default_args` → DAG definition → tasks → dependencies (`>>`).
- `start_date`, `schedule` (e.g. `timedelta(days=1)` or cron string), `catchup=False` to avoid backfilling every past interval.
- Retries, email on failure, logs per task in the UI. Use the Grid/Graph view to monitor.

## 6. Apache Kafka (event streaming)
- **Event** = a record that something happened (key, value, timestamp).
- **Broker** = Kafka server; a **cluster** has several brokers.
- **Topic** = named stream of events, split into **partitions** (ordered logs) and **replicated** for fault tolerance.
- **Producer** writes events to a topic; **consumer** reads them; consumers in a **consumer group** share partitions.
- Events are kept for a retention period, so consumers can **replay** from an offset (`--from-beginning`).
- **ZooKeeper** (older) or **KRaft** (newer, built-in) manages cluster metadata.
- **Kafka Connect** moves data between Kafka and other systems; **Kafka Streams** processes streams in apps.

## Course project
**Road traffic / toll data**:
1. **Airflow part** — DAG `ETL_toll_data` built with BashOperator: unzip → extract from CSV, TSV and fixed-width files → consolidate → transform → staging. (See `../project/`.)
2. **Kafka part** — streaming pipeline: a **toll traffic simulator** produces vehicle events to topic `toll`; a Python **streaming data reader** consumes them and inserts into a MySQL table `livetolldata`.

## Interview questions
1. **What is a DAG and why acyclic?** Graph of tasks with dependencies; no cycles so it always has a start and end.
2. **Scheduler vs executor in Airflow?** Scheduler decides when tasks are ready; executor runs them.
3. **Why `catchup=False`?** Otherwise Airflow runs every missed interval since `start_date`.
4. **Batch vs streaming — when each?** Batch for periodic reports; streaming for real-time needs (fraud, tracking).
5. **What is a Kafka partition?** An ordered, append-only log; unit of parallelism and ordering.
6. **How do you make a pipeline idempotent?** Overwrite or upsert by key, use high-water marks, avoid side effects on re-runs.
