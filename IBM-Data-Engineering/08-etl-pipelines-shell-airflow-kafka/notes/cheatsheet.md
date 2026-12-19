# Course 8 — Shell ETL, Airflow and Kafka cheat sheet

## Shell ETL
```bash
cut -d':' -f1,3,6 /etc/passwd | tr ':' ',' > extracted.csv          # extract + transform
psql -U postgres -d template1 -c "\copy users FROM 'extracted.csv' DELIMITERS ',' CSV;"   # load
```
Schedule: `0 0 * * * /home/project/etl.sh` (cron).

## Airflow DAG skeleton
```python
from datetime import timedelta
import pendulum
from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.python import PythonOperator

default_args = {
    "owner": "An Truong",
    "start_date": pendulum.today("UTC"),
    "email": ["me@example.com"],
    "email_on_failure": True,
    "retries": 1,
    "retry_delay": timedelta(minutes=5),
}

with DAG(
    dag_id="my_etl",
    default_args=default_args,
    description="Example ETL",
    schedule=timedelta(days=1),      # or "0 6 * * *", "@daily"
    catchup=False,
) as dag:
    extract = BashOperator(task_id="extract", bash_command="cut -d, -f1-4 in.csv > out.csv")
    transform = PythonOperator(task_id="transform", python_callable=my_function)
    load = BashOperator(task_id="load", bash_command="echo load")

    extract >> transform >> load          # dependencies
    # fan-out / fan-in:  a >> [b, c] >> d
```
Older style (still in the course labs): `dag = DAG(...)` then `BashOperator(..., dag=dag)`; `schedule_interval=` instead of `schedule=`.

## Airflow CLI
```bash
airflow dags list
airflow dags list-import-errors           # why a DAG doesn't show up
airflow dags unpause my_etl
airflow dags trigger my_etl
airflow tasks list my_etl
airflow tasks test my_etl extract 2026-12-13   # run one task, no state saved
airflow dags list-runs -d my_etl
airflow standalone                         # local dev: webserver + scheduler + user
```
Deploy a DAG = copy the `.py` file into `$AIRFLOW_HOME/dags/`.

## Kafka CLI (lab layout: kafka_2.13-3.x)
```bash
# start (KRaft mode)
KAFKA_CLUSTER_ID=$(bin/kafka-storage.sh random-uuid)
bin/kafka-storage.sh format -t $KAFKA_CLUSTER_ID -c config/kraft/server.properties
bin/kafka-server-start.sh config/kraft/server.properties

# topics
bin/kafka-topics.sh --create --topic toll --bootstrap-server localhost:9092 --partitions 1 --replication-factor 1
bin/kafka-topics.sh --list --bootstrap-server localhost:9092
bin/kafka-topics.sh --describe --topic toll --bootstrap-server localhost:9092

# produce / consume
bin/kafka-console-producer.sh --topic toll --bootstrap-server localhost:9092
bin/kafka-console-consumer.sh --topic toll --from-beginning --bootstrap-server localhost:9092
bin/kafka-console-consumer.sh --topic toll --group g1 --bootstrap-server localhost:9092
bin/kafka-consumer-groups.sh --describe --group g1 --bootstrap-server localhost:9092
```

## Kafka in Python (kafka-python)
```python
from kafka import KafkaProducer, KafkaConsumer
import json

producer = KafkaProducer(bootstrap_servers="localhost:9092",
                         value_serializer=lambda v: json.dumps(v).encode())
producer.send("toll", {"vehicle_id": 123, "type": "car", "plaza": 4})
producer.flush()

consumer = KafkaConsumer("toll", bootstrap_servers="localhost:9092",
                         auto_offset_reset="earliest", group_id="toll-reader")
for msg in consumer:
    timestamp, vehicle_id, vehicle_type, plaza_id = msg.value.decode().split(",")
    # INSERT INTO livetolldata ... (mysql.connector, parameterised)
```

## Fixed-width / delimiter tricks used in the toll project
```bash
cut -c59-67 payment-data.txt | tr ' ' ','             # characters 59-67
cut -f5-7 tollplaza-data.tsv | tr '\t' ',' | tr -d '\r'
paste -d',' a.csv b.csv c.csv                          # combine columns
```
