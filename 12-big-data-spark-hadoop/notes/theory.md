# Course 12 — Introduction to Big Data with Spark and Hadoop: theory review

## 1. Big data
- The **5 Vs**: Volume, Velocity, Variety, Veracity, Value.
- Too big/fast for one machine → **distributed** storage and computing on clusters of commodity hardware.
- **Parallel processing**: split data, process pieces at the same time, combine results.

## 2. Hadoop ecosystem
| Component | Role |
|---|---|
| **HDFS** | Distributed file system: files split into **blocks** (128 MB), each **replicated** (default 3) across DataNodes; **NameNode** keeps metadata |
| **MapReduce** | Batch processing model: **map** (emit key-value pairs) → shuffle/sort → **reduce** (aggregate per key); writes to disk between steps → slow |
| **YARN** | Resource manager: allocates CPU/memory to jobs on the cluster |
| **Hive** | SQL-like queries (HiveQL) on HDFS data; table metadata in the metastore; good for batch/warehouse |
| **HBase** | Wide-column NoSQL on HDFS for random real-time reads/writes |
| Others | Pig (scripting), Sqoop (RDBMS ↔ HDFS), Flume (logs), ZooKeeper (coordination) |

## 3. Apache Spark
- Fast, general-purpose distributed engine; keeps data **in memory** → much faster than MapReduce for iterative work.
- APIs in Python (**PySpark**), Scala, Java, R, SQL.
- Components: **Spark Core**, **Spark SQL** (DataFrames), **Structured Streaming**, **MLlib**, GraphX.
- Runs on YARN, Kubernetes, standalone, or locally.

## 4. Spark architecture
- **Driver** program (runs your code, builds the plan, holds the `SparkSession`/`SparkContext`).
- **Cluster manager** allocates resources; **executors** on worker nodes run **tasks** on **partitions** of data.
- **Job** → split into **stages** (at shuffle boundaries) → each stage into **tasks** (one per partition).

## 5. RDDs and DataFrames
- **RDD** (Resilient Distributed Dataset): low-level, immutable, partitioned collection; fault tolerant via **lineage** (recompute lost partitions).
- **DataFrame**: distributed table with a schema; optimised by **Catalyst** optimizer and **Tungsten** engine → prefer it over RDDs.
- **Dataset**: typed DataFrame (Scala/Java).
- **Transformations** are **lazy** (`select`, `filter`, `groupBy`, `join`); **actions** trigger execution (`show`, `count`, `collect`, `write`).
- **Narrow** transformation (no data movement, e.g. `filter`) vs **wide** (shuffle across the network, e.g. `groupBy`, `join`) — shuffles are expensive.
- **Caching** (`cache()`/`persist()`) for reused DataFrames.

## 6. Spark SQL
- Register a DataFrame as a **temporary view** and query with SQL; same optimizer as the DataFrame API.
- Reads/writes many sources: CSV, JSON, **Parquet** (columnar, compressed — preferred), ORC, JDBC databases, Hive tables.

## 7. Running and tuning
- `spark-submit` for applications; configure executors' memory and cores; `--master local[*]` for local.
- **Spark UI** (port 4040): jobs, stages, tasks, storage, SQL plans — used to find slow stages and skew.
- Tuning ideas: right number of partitions, avoid `collect()` on big data, broadcast small tables in joins, filter early, use Parquet.

## 8. Spark Structured Streaming (intro)
- Treats a stream as an unbounded table; micro-batch processing; sources like Kafka, files, sockets; sinks like files, Kafka, console.

## Course project / labs
Hadoop labs (HDFS commands, MapReduce word count, Hive), Spark labs (RDDs, DataFrames, Spark SQL), running Spark on Kubernetes, and a final assignment on Spark DataFrames and SQL with an employee dataset.

## Interview questions
1. **Why is Spark faster than MapReduce?** In-memory processing, DAG optimisation, less disk I/O.
2. **Transformation vs action? What is lazy evaluation?** Transformations build a plan; actions execute it.
3. **Narrow vs wide transformations?** Wide requires a shuffle across the network.
4. **RDD vs DataFrame?** DataFrame has a schema and is optimised by Catalyst; use it by default.
5. **How does HDFS achieve fault tolerance?** Block replication across nodes; NameNode tracks locations.
6. **Why Parquet?** Columnar: read only needed columns, compression, predicate pushdown.
