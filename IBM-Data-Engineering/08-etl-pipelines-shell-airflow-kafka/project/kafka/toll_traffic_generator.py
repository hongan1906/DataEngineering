"""Simulate vehicles passing toll plazas and publish each pass to a Kafka topic.

Message format (one CSV line per event):
    <timestamp>,<vehicle_id>,<vehicle_type>,<plaza_id>
    e.g.  Sat Dec 13 09:30:12 2026,4713872,car,4003

Usage:  python toll_traffic_generator.py --topic toll --count 100000
"""
import argparse
import random
import time
from datetime import datetime

VEHICLE_TYPES = ("car", "car", "car", "car", "car", "car",  # weighted: cars are most common
                 "car", "truck", "truck", "van", "van", "bus", "bus", "motorcycle")
PLAZA_IDS = range(4000, 4011)


def make_event(now=None, rng=random):
    ts = (now or datetime.now()).strftime("%a %b %d %H:%M:%S %Y")
    return f"{ts},{rng.randint(1_000_000, 9_999_999)},{rng.choice(VEHICLE_TYPES)},{rng.choice(PLAZA_IDS)}"


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--topic", default="toll")
    p.add_argument("--bootstrap", default="localhost:9092")
    p.add_argument("--count", type=int, default=100_000)
    p.add_argument("--max-delay", type=float, default=1.0, help="max seconds between vehicles")
    args = p.parse_args()

    from kafka import KafkaProducer  # imported here so tests don't need a broker
    producer = KafkaProducer(bootstrap_servers=args.bootstrap)
    for _ in range(args.count):
        message = make_event()
        producer.send(args.topic, message.encode("utf-8"))
        print(message)
        time.sleep(random.random() * args.max_delay)
    producer.flush()


if __name__ == "__main__":
    main()
