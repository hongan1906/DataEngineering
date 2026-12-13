"""Consume toll events from Kafka and insert them into MySQL table livetolldata.

Connection settings come from environment variables:
    KAFKA_BOOTSTRAP (default localhost:9092), TOPIC (default toll)
    MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE (default tolldata)

Usage:  python streaming_data_reader.py
"""
import os
from datetime import datetime

INSERT_SQL = "INSERT INTO livetolldata (timestamp, vehicle_id, vehicle_type, toll_plaza_id) VALUES (%s, %s, %s, %s)"


def parse_message(raw: bytes):
    """'Sat Dec 13 09:30:12 2026,4713872,car,4003' -> (datetime, int, str, int)."""
    timestamp, vehicle_id, vehicle_type, plaza_id = raw.decode("utf-8").strip().split(",")
    ts = datetime.strptime(timestamp, "%a %b %d %H:%M:%S %Y")
    return ts, int(vehicle_id), vehicle_type, int(plaza_id)


def main():
    import mysql.connector
    from kafka import KafkaConsumer

    conn = mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "localhost"),
        port=int(os.getenv("MYSQL_PORT", "3306")),
        user=os.getenv("MYSQL_USER", "root"),
        password=os.environ["MYSQL_PASSWORD"],
        database=os.getenv("MYSQL_DATABASE", "tolldata"),
    )
    cursor = conn.cursor()
    print("Connected to database")

    consumer = KafkaConsumer(
        os.getenv("TOPIC", "toll"),
        bootstrap_servers=os.getenv("KAFKA_BOOTSTRAP", "localhost:9092"),
        group_id="toll-reader",
        auto_offset_reset="earliest",
    )
    print("Connected to Kafka; reading messages...")
    for msg in consumer:
        row = parse_message(msg.value)
        cursor.execute(INSERT_SQL, row)
        conn.commit()
        print("Inserted:", row)


if __name__ == "__main__":
    main()
