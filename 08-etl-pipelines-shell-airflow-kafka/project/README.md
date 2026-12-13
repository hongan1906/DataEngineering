# Toll Data Pipelines — Apache Airflow (batch) + Apache Kafka (streaming)

Final assignment for the IBM course *ETL and Data Pipelines with Shell, Airflow and Kafka*. It has two parts:

1. **Airflow part** (below): a batch ETL DAG that consolidates toll data files.
2. **[Kafka part](#kafka-part--streaming-toll-data)**: a streaming pipeline from a traffic simulator into MySQL.

**Scenario:** each national highway is run by a different toll operator, each with its own IT setup and file format. This pipeline collects traffic data from a **CSV**, a **TSV** and a **fixed-width** file, consolidates it into one CSV, transforms it, and loads it into a staging area — orchestrated as an Apache Airflow DAG built only with `BashOperator`.

## Pipeline

```
unzip_data ─► extract_data_from_csv ─► extract_data_from_tsv ─► extract_data_from_fixed_width ─► consolidate_data ─► transform_data
```

| Task | What it does | Output |
|---|---|---|
| `unzip_data` | `tar -xzf tolldata.tgz` into `staging/` | raw files |
| `extract_data_from_csv` | Rowid, Timestamp, Anonymized Vehicle number, Vehicle type from `vehicle-data.csv` (`cut -d, -f1-4`) | `csv_data.csv` |
| `extract_data_from_tsv` | Number of axles, Tollplaza id, Tollplaza code from `tollplaza-data.tsv` (`cut -f5-7`, tabs → commas, strip `\r`) | `tsv_data.csv` |
| `extract_data_from_fixed_width` | Type of Payment code, Vehicle Code from `payment-data.txt` (chars 59–67) | `fixed_width_data.csv` |
| `consolidate_data` | `paste -d,` the three files side by side | `extracted_data.csv` |
| `transform_data` | Upper-case the `Vehicle type` column with `tr` | `transformed_data.csv` |

Final column order:
`Rowid, Timestamp, Anonymized Vehicle number, Vehicle type, Number of axles, Tollplaza id, Tollplaza code, Type of Payment code, Vehicle Code`

Example output row:
```
1,Thu Aug 19 21:56:04 2021,216739,CAR,2,5506,PC7D62772,PTE,VC859
```

## Repository layout

```
project/
├── dags/
│   └── ETL_toll_data.py          # the DAG (Exercise 1 + 2)
├── scripts/
│   ├── make_sample_data.py       # builds a sample tolldata.tgz in the course's format
│   └── run_pipeline_local.sh     # same bash commands as the DAG, no Airflow needed
├── tests/
│   └── test_dag.py               # DAG integrity tests (pytest)
├── kafka/                        # streaming part (generator, reader, MySQL table)
├── screenshots/                  # put the assignment screenshots here
├── data/                         # local data (git-ignored except sample/)
├── docker-compose.yml            # run Airflow locally
└── requirements.txt
```

## Data source

The course dataset:
```bash
curl -o tolldata.tgz "https://cf-courses-data.s3.us.cloud-object-storage.appdomain.cloud/IBM-DB0250EN-SkillsNetwork/labs/Final%20Assignment/tolldata.tgz"
```
If you can't download it, `python scripts/make_sample_data.py data/sample` generates a 20-row sample with the same layout (including the TSV's Windows line endings).

## How to run

### Option A — IBM Skills Network lab (for the graded screenshots)
```bash
sudo mkdir -p /home/project/airflow/dags/finalassignment/staging
sudo chmod -R 777 /home/project/airflow/dags/finalassignment
sudo curl "<dataset url above>" -o /home/project/airflow/dags/finalassignment/tolldata.tgz

cp dags/ETL_toll_data.py /home/project/airflow/dags/       # "submit" the DAG
airflow dags list | grep ETL_toll_data                     # submit_dag.jpg
airflow dags list-import-errors                            # if it's missing
airflow dags unpause ETL_toll_data                         # unpause_trigger_dag.jpg
airflow dags trigger ETL_toll_data
airflow tasks list ETL_toll_data                           # dag_tasks.jpg
airflow dags list-runs -d ETL_toll_data                    # dag_runs.jpg
```

### Option B — locally with Docker
```bash
mkdir -p data/docker_run/staging && chmod -R 777 data/docker_run
python scripts/make_sample_data.py data/sample
cp data/sample/tolldata.tgz data/docker_run/
docker compose up
```
Open http://localhost:8080 (user `admin`, password in the container log). The DAG reads `TOLL_BASE_DIR`, so the same file works in the lab and in Docker.

### Option C — no Airflow at all
```bash
python scripts/make_sample_data.py data/sample
mkdir -p data/local_run && cp data/sample/tolldata.tgz data/local_run/
bash scripts/run_pipeline_local.sh data/local_run
```

### Tests
```bash
pip install -r requirements.txt   # Airflow 2.10.x needs Python 3.9–3.12
pytest -q
```

## Notes
- Built for **Airflow 2.4+** (uses `schedule=`). On an older Airflow, change it to `schedule_interval=timedelta(days=1)`.
- `start_date` is "today" (as the assignment asks) via `pendulum.today("UTC")`; trigger the DAG manually to run it right away.
- Replace `owner` and `email` in `default_args` with your own details.
- `transform_data` upper-cases **only** the vehicle type column (`tr` on that column, then `paste` back) instead of the whole line, so timestamps stay intact.

## Screenshots
See [`screenshots/README.md`](screenshots/README.md) for the full checklist.

## Kafka part — streaming toll data

> **Note:** I rebuilt this part after finishing the course, because the lab environment wasn't saved. It follows the course brief, but it is not the exact code I submitted. The final assignment was graded 84% (AI-graded option).

```
toll_traffic_generator.py ──► Kafka topic "toll" ──► streaming_data_reader.py ──► MySQL tolldata.livetolldata
 (producer, 1 event per vehicle)                       (consumer group toll-reader)
```

| File | Purpose |
|---|---|
| [`kafka/toll_traffic_generator.py`](kafka/toll_traffic_generator.py) | Producer: random vehicle passes `<timestamp>,<vehicle_id>,<vehicle_type>,<plaza_id>` |
| [`kafka/streaming_data_reader.py`](kafka/streaming_data_reader.py) | Consumer: parses each message and inserts it with a parameterised `INSERT` |
| [`kafka/livetolldata.sql`](kafka/livetolldata.sql) | MySQL database + table, check queries |
| [`kafka/commands.sh`](kafka/commands.sh) | Start Kafka (KRaft), create the topic, run producer and consumer |
| [`kafka/test_kafka_parts.py`](kafka/test_kafka_parts.py) | Broker-free test: every generated message parses correctly |

```bash
pip install kafka-python mysql-connector-python
cd kafka && pytest -q          # 2 passed (no broker needed)
```
Running it end to end needs a Kafka broker and MySQL; the steps are in `kafka/commands.sh`. Connection settings come from environment variables, so no password is in the code.

**What I learned:** Kafka decouples the producer from the consumer. The simulator keeps publishing even if the database is down, and the consumer group continues from its last committed offset when it restarts.
