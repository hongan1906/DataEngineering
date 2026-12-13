# Course 1 — cheat sheet: vocabulary and quick comparisons

This course is mostly concepts, so this sheet is a glossary plus comparison tables to revise from.

## Glossary
| Term | One-line meaning |
|---|---|
| ACID | Atomicity, Consistency, Isolation, Durability — transaction guarantees of an RDBMS |
| BASE | Basically Available, Soft state, Eventually consistent — typical NoSQL trade-off |
| CAP theorem | A distributed system can fully guarantee only 2 of Consistency, Availability, Partition tolerance |
| Schema-on-write | Data must fit the schema when written (warehouse, RDBMS) |
| Schema-on-read | Structure applied when data is read (data lake) |
| Batch processing | Process data in scheduled chunks |
| Stream processing | Process events continuously as they arrive |
| Idempotent | Running a job twice gives the same result as once |
| Data lineage | Record of where data came from and how it changed |
| Metadata | Data about data (schema, owner, update time) |
| Data mart | Department-level subset of a warehouse |
| Lakehouse | Data lake with warehouse features (ACID tables, SQL) |
| Orchestration | Scheduling and coordinating pipeline tasks (Airflow) |

## Pick the right store
| Need | Choose |
|---|---|
| Orders, payments, inventory transactions | RDBMS (MySQL, PostgreSQL, Db2) |
| Product catalog with varying attributes | Document DB (MongoDB) |
| Huge write volume, time series, always-on | Wide-column (Cassandra) |
| Cache, sessions | Key-value (Redis) |
| Relationships (social network, supply network) | Graph (Neo4j) |
| Company-wide reporting | Data warehouse |
| Keep everything raw, cheap | Data lake (object storage) |

## File formats
| Format | Type | Notes |
|---|---|---|
| CSV / TSV | Structured text | Simple; delimiter and quoting issues |
| Fixed-width | Structured text | Fields defined by character position |
| JSON | Semi-structured | Nested; APIs and MongoDB |
| XML | Semi-structured | Tags; older enterprise systems |
| Parquet / ORC | Columnar binary | Compressed, fast for analytics (Spark) |
| Avro | Row binary | Schema evolution; common with Kafka |

## ETL vs ELT at a glance
| | ETL | ELT |
|---|---|---|
| Transform where | Separate engine, before load | Inside target warehouse/lake |
| Raw data kept? | Usually no | Yes |
| Typical era/tools | On-prem DW, Informatica, Bash/Python | Cloud DW, dbt, Snowflake, BigQuery |
| Best for | Strict structure, sensitive data cleaned early | Large volumes, flexible analysis |
