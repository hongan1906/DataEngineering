"""Broker-free tests: the generator's message format must be what the reader parses."""
import random
from datetime import datetime

from streaming_data_reader import parse_message
from toll_traffic_generator import PLAZA_IDS, VEHICLE_TYPES, make_event


def test_roundtrip():
    rng = random.Random(1)
    now = datetime(2026, 12, 13, 9, 30, 12)
    msg = make_event(now, rng)
    ts, vehicle_id, vtype, plaza = parse_message(msg.encode())
    assert ts == now
    assert 1_000_000 <= vehicle_id <= 9_999_999
    assert vtype in VEHICLE_TYPES
    assert plaza in PLAZA_IDS


def test_many_messages_parse():
    rng = random.Random(2)
    for _ in range(500):
        parse_message(make_event(rng=rng).encode())
