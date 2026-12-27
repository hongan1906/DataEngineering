"""Makes small FAKE raw files in the same format as the API, for tests only. Not real port calls.

    python tests/sample_data.py raw_sample
"""
import gzip
import json
import random
import sys
from datetime import datetime, timedelta
from pathlib import Path

PORTS = {"FIHEL": "Helsinki", "FIKTK": "Kotka", "FITKU": "Turku", "FIRAU": "Rauma"}
TYPES = {"20": "passenger car ferry", "40": "roro", "50": "container ship", "70": "dry cargo vessel", "81": "oil tanker"}


def iso(t):
    return t.strftime("%Y-%m-%dT%H:%M:%S.000Z") if t else None


def make(raw_dir, days_per_month=3, months=24, seed=1):
    rnd = random.Random(seed)
    raw = Path(raw_dir)
    raw.mkdir(parents=True, exist_ok=True)

    def save(name, data):
        (raw / f"{name}.json.gz").write_bytes(gzip.compress(json.dumps(data).encode()))

    save("ports", {"ssnLocations": {"features": [
        {"locode": k, "geometry": None, "properties": {"locationName": v, "country": "Finland"}} for k, v in PORTS.items()]}})
    save("code-descriptions", {"vesselTypes": [{"code": k, "descriptionEn": v} for k, v in TYPES.items()]})

    call_id = 0
    for m in range(months):
        for d in range(1, days_per_month + 1):
            day, calls = datetime(2024 + m // 12, m % 12 + 1, d), []
            for _ in range(12):
                call_id += 1
                vtype = int(rnd.choice(list(TYPES)))
                ata = day + timedelta(minutes=rnd.randrange(0, 1300))
                delay = 0 if vtype == 20 and rnd.random() < 0.5 else round(rnd.gauss(20, 90))
                eta = ata - timedelta(minutes=delay)
                updated = ata - timedelta(hours=rnd.choice([2, 12, 48, 100, 400]))
                roll = rnd.random()
                if roll < 0.05:
                    updated = ata + timedelta(hours=2)
                elif roll < 0.08:
                    eta = updated = None
                elif roll < 0.10:
                    eta = ata + timedelta(days=31)
                area = {"portAreaCode": "A1", "eta": iso(eta), "etaTimestamp": iso(updated), "etaSource": "Agent",
                        "ata": iso(ata), "ataTimestamp": iso(ata), "ataSource": "Port"}
                areas = [area]
                if rnd.random() < 0.1:  # the ship moves to a second area of the same port
                    areas.append({**area, "portAreaCode": "A2", "ata": iso(ata + timedelta(hours=9))})
                calls.append({"portCallId": call_id, "portCallTimestamp": iso(ata), "portToVisit": rnd.choice([*PORTS, "FIXXX"]),
                              "vesselName": f"Test {call_id}", "imoLloyds": 9000000 + call_id, "mmsi": 230000000 + call_id,
                              "vesselTypeCode": vtype if rnd.random() > 0.02 else None, "portAreaDetails": areas})
            calls.append({"portCallId": 10**6 + call_id, "portToVisit": "FIHEL", "portAreaDetails": []})
            if d == 1:  # the same call again in the next file, with a newer version
                carry = {**calls[0], "portCallTimestamp": iso(day + timedelta(days=5)), "vesselName": "Newest version"}
            if d == 2:
                calls.append(carry)
            save(f"port_calls_{day:%Y-%m-%d}", {"dataUpdatedTime": iso(day), "portCalls": calls})
    return call_id


if __name__ == "__main__":
    print(make(sys.argv[1] if len(sys.argv) > 1 else "raw_sample"), "fake port calls")
