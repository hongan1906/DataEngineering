"""Silver, local version: flatten the raw files into DuckDB.

Builds the same three tables as databricks/01_bronze_silver.py, so the dbt project runs on both.

    python -m ingest.load_duckdb
"""
import argparse
import gzip
import json
from datetime import datetime
from pathlib import Path

import duckdb
import pandas as pd

SCHEMA = "port_calls_silver"
TEXT, INT, TIME = "varchar", "bigint", "timestamp"
COLUMNS = {
    "port_call_id": INT, "area_no": INT, "port_code": TEXT, "prev_port_code": TEXT, "next_port_code": TEXT,
    "vessel_name": TEXT, "imo": INT, "mmsi": INT, "nationality": TEXT, "vessel_type_code": INT,
    "port_area_code": TEXT, "port_area_name": TEXT, "berth_code": TEXT, "berth_name": TEXT,
    "eta": TIME, "eta_updated_at": TIME, "eta_source": TEXT,
    "ata": TIME, "ata_updated_at": TIME, "ata_source": TEXT,
    "etd": TIME, "atd": TIME, "port_call_updated_at": TIME, "source_file": TEXT,
}  # fmt: skip


def read(path):
    return json.loads(gzip.decompress(Path(path).read_bytes()))


def ts(value):
    """'2026-12-26T06:00:00.000Z' -> naive UTC datetime. All times in the project are UTC."""
    return datetime.fromisoformat(value.replace("Z", "+00:00")).replace(tzinfo=None) if value else None


def flatten(data, source_file):
    """One row per port call and port area. Port calls without an area have no times, so they drop out."""
    for c in data["portCalls"]:
        for n, a in enumerate(c.get("portAreaDetails") or [], 1):
            yield (
                c["portCallId"], n, c.get("portToVisit"), c.get("prevPort"), c.get("nextPort"),
                c.get("vesselName"), c.get("imoLloyds"), c.get("mmsi"), c.get("nationality"),
                c.get("vesselTypeCode"), a.get("portAreaCode"), a.get("portAreaName"),
                a.get("berthCode"), a.get("berthName"),
                ts(a.get("eta")), ts(a.get("etaTimestamp")), a.get("etaSource"),
                ts(a.get("ata")), ts(a.get("ataTimestamp")), a.get("ataSource"),
                ts(a.get("etd")), ts(a.get("atd")), ts(c.get("portCallTimestamp")), source_file,
            )  # fmt: skip


def write(con, table, columns, rows):
    df = pd.DataFrame(rows, columns=list(columns), dtype=object)  # object: keeps large ids as integers
    con.register("incoming", df)
    cols = ", ".join(f"cast({c} as {t}) as {c}" for c, t in columns.items())
    con.execute(f"create or replace table {SCHEMA}.{table} as select {cols} from incoming")
    con.unregister("incoming")


def load(raw_dir="raw", db="warehouse.duckdb"):
    raw = Path(raw_dir)
    files = sorted(raw.glob("port_calls_*.json.gz"))
    if not files:
        raise SystemExit(f"No raw files in {raw.resolve()}. Run ingest.download first.")
    con = duckdb.connect(str(db))
    con.execute(f"create schema if not exists {SCHEMA}")

    write(con, "all_areas", COLUMNS, [r for f in files for r in flatten(read(f), f.name)])
    # The same port call can be in two daily files (arrival at midnight): keep the newest version.
    con.execute(f"""
        create or replace table {SCHEMA}.port_call_areas as
        select * from {SCHEMA}.all_areas
        qualify row_number() over (
            partition by port_call_id, area_no order by port_call_updated_at desc nulls last, source_file desc) = 1
    """)
    con.execute(f"drop table {SCHEMA}.all_areas")

    features = read(raw / "ports.json.gz")["ssnLocations"]["features"]
    write(con, "ports", {"port_code": TEXT, "port_name": TEXT, "country": TEXT},
          {(f["locode"], f["properties"].get("locationName"), f["properties"].get("country")) for f in features})
    types = read(raw / "code-descriptions.json.gz")["vesselTypes"]
    write(con, "vessel_types", {"vessel_type_code": INT, "vessel_type": TEXT},
          {(int(t["code"]), t.get("descriptionEn")) for t in types})

    n = con.execute(f"select count(*) from {SCHEMA}.port_call_areas").fetchone()[0]
    con.close()
    print(f"{len(files)} raw files -> {n} rows in {SCHEMA}.port_call_areas")
    return n


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--raw-dir", default="raw")
    p.add_argument("--db", default="warehouse.duckdb")
    a = p.parse_args()
    load(a.raw_dir, a.db)
