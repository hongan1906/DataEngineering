# IBM Data Engineering Professional Certificate — notes & projects

My learning repository for the [IBM Data Engineering Professional Certificate](https://www.coursera.org/professional-certificates/ibm-data-engineer) (Coursera, 16 courses).
For every course there is a **theory review**, a **syntax cheat sheet** and, where the course has one, the **project**.

Projects marked *rebuilt* were written again after the course because the IBM lab environments don't keep files; each of those READMEs says so at the top.

## Courses

| # | Course | Theory | Cheat sheet | Project |
|---|---|---|---|---|
| 1 | [Introduction to Data Engineering](01-introduction-to-data-engineering/) | [theory](01-introduction-to-data-engineering/notes/theory.md) | [syntax](01-introduction-to-data-engineering/notes/cheatsheet.md) | — theory course |
| 2 | [Python for Data Science & AI: Hands-On Development](02-python-for-data-science-ai/) | [theory](02-python-for-data-science-ai/notes/theory.md) | [syntax](02-python-for-data-science-ai/notes/cheatsheet.md) | — quizzes and exam only |
| 3 | [Python Project for Data Engineering](03-python-project-for-data-engineering/) | [theory](03-python-project-for-data-engineering/notes/theory.md) | [syntax](03-python-project-for-data-engineering/notes/cheatsheet.md) | [✅ project](03-python-project-for-data-engineering/project/) |
| 4 | [Introduction to Relational Databases (RDBMS)](04-introduction-to-relational-databases/) | [theory](04-introduction-to-relational-databases/notes/theory.md) | [syntax](04-introduction-to-relational-databases/notes/cheatsheet.md) | [✅ project](04-introduction-to-relational-databases/project/) |
| 5 | [Databases and SQL for Data Science with Python](05-databases-and-sql-with-python/) | [theory](05-databases-and-sql-with-python/notes/theory.md) | [syntax](05-databases-and-sql-with-python/notes/cheatsheet.md) | [✅ project](05-databases-and-sql-with-python/project/) |
| 6 | [Hands-on Introduction to Linux Commands and Shell Scripting](06-linux-commands-and-shell-scripting/) | [theory](06-linux-commands-and-shell-scripting/notes/theory.md) | [syntax](06-linux-commands-and-shell-scripting/notes/cheatsheet.md) | [✅ project](06-linux-commands-and-shell-scripting/project/) |
| 7 | [Relational Database Administration (DBA)](07-relational-database-administration/) | [theory](07-relational-database-administration/notes/theory.md) | [syntax](07-relational-database-administration/notes/cheatsheet.md) | [✅ project](07-relational-database-administration/project/) |
| 8 | [ETL and Data Pipelines with Shell, Airflow and Kafka](08-etl-pipelines-shell-airflow-kafka/) | [theory](08-etl-pipelines-shell-airflow-kafka/notes/theory.md) | [syntax](08-etl-pipelines-shell-airflow-kafka/notes/cheatsheet.md) | [✅ project](08-etl-pipelines-shell-airflow-kafka/project/) |
| 9 | [Data Warehouse Fundamentals](09-data-warehouse-fundamentals/) | [theory](09-data-warehouse-fundamentals/notes/theory.md) | [syntax](09-data-warehouse-fundamentals/notes/cheatsheet.md) | [✅ project](09-data-warehouse-fundamentals/project/) |
| 10 | [BI Dashboards with IBM Cognos Analytics and Google Looker](10-bi-dashboards-cognos-looker/) | [theory](10-bi-dashboards-cognos-looker/notes/theory.md) | [syntax](10-bi-dashboards-cognos-looker/notes/cheatsheet.md) | [✅ project](10-bi-dashboards-cognos-looker/project/) |
| 11 | [Introduction to NoSQL Databases](11-introduction-to-nosql-databases/) | [theory](11-introduction-to-nosql-databases/notes/theory.md) | [syntax](11-introduction-to-nosql-databases/notes/cheatsheet.md) | [✅ project](11-introduction-to-nosql-databases/project/) |
| 12 | [Introduction to Big Data with Spark and Hadoop](12-big-data-spark-hadoop/) | [theory](12-big-data-spark-hadoop/notes/theory.md) | [syntax](12-big-data-spark-hadoop/notes/cheatsheet.md) | [✅ project](12-big-data-spark-hadoop/project/) |
| 13 | [Machine Learning with Apache Spark](13-machine-learning-with-spark/) | [theory](13-machine-learning-with-spark/notes/theory.md) | [syntax](13-machine-learning-with-spark/notes/cheatsheet.md) | [✅ project](13-machine-learning-with-spark/project/) |
| 14 | [Data Engineering Capstone Project](14-data-engineering-capstone/) | [theory](14-data-engineering-capstone/notes/theory.md) | [syntax](14-data-engineering-capstone/notes/cheatsheet.md) | [✅ project](14-data-engineering-capstone/project/) |
| 15 | [Generative AI: Elevate your Data Engineering Career](15-generative-ai-for-data-engineering/) | [theory](15-generative-ai-for-data-engineering/notes/theory.md) | [syntax](15-generative-ai-for-data-engineering/notes/cheatsheet.md) | — theory course |
| 16 | [Data Engineering Career Guide and Interview Preparation](16-career-guide-interview-prep/) | [theory](16-career-guide-interview-prep/notes/theory.md) | [syntax](16-career-guide-interview-prep/notes/cheatsheet.md) | — theory course |

## Featured projects

- **[SoftCart data platform](14-data-engineering-capstone/project/)** (capstone) — MySQL OLTP, MongoDB catalog, PostgreSQL star-schema warehouse, Python incremental ETL, Airflow, Spark analytics and ML, all runnable with Docker Compose.
- **[Toll data pipelines: Airflow + Kafka](08-etl-pipelines-shell-airflow-kafka/project/)** — batch DAG consolidating CSV, TSV and fixed-width files (with DAG tests), plus a Kafka producer → consumer → MySQL streaming pipeline.
- **[Solid waste data warehouse](09-data-warehouse-fundamentals/project/)** — star schema in PostgreSQL with GROUPING SETS, ROLLUP, CUBE and a materialized view.
- **[Coffee shop sales database](04-introduction-to-relational-databases/project/)** — normalized (3NF) PostgreSQL schema with constraints, a reporting view and a materialized view.
- **[Spark ML pipeline](13-machine-learning-with-spark/project/)** — feature engineering, linear regression, evaluation and model persistence in Spark MLlib.
- **[MongoDB → Cassandra lab](11-introduction-to-nosql-databases/project/)** — import, aggregate, export and re-model movie data across two NoSQL stores.

## Other projects

- **[COLEDEK23 / TPC-H Snowflake analytics](COLEDEK23/tpch-snowflake-analytics/)** — medallion pipeline with tasks, data quality checks, UDFs and Snowpark on Snowflake's TPC-H sample data (copied from [tpch-snowflake-analytics](https://github.com/hongan1906/tpch-snowflake-analytics)).

## Skills covered

SQL (MySQL, PostgreSQL, Db2) · Python (pandas, DB-API) · Bash & cron · data modelling (normalisation, star schema) · ETL / ELT · Apache Airflow · Apache Kafka · MongoDB · Cassandra · Hadoop · Apache Spark (SQL, MLlib) · BI dashboards · Docker

## Repository layout

```
NN-course-name/
├── README.md          what the course covers + what is still to add
├── notes/
│   ├── theory.md      concepts in my own words + interview questions
│   └── cheatsheet.md  syntax and commands with short examples
└── project/           lab / final assignment (courses with a project)
```

## About me

I'm An Truong, a supply chain and procurement professional (Schneider Electric, KONE, Mitsubishi Logisnext) building data engineering skills on top of operations experience. Based in Helsinki.  
**YADA — Yet An-other Data Anthusiast.**

<sub>Course datasets are provided by IBM Skills Network; this is my personal learning repository, not an official IBM repository.</sub>
