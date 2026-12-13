"""Load the three Chicago CSVs into SQLite and run every query in sql/01 and sql/02.

Usage:
    python scripts/run_queries.py                    # made-up sample in data/sample
    python scripts/run_queries.py --data data/full   # real files from the course / Chicago data portal
"""
import argparse
import sqlite3
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
FILES = {
    "CENSUS_DATA": "ChicagoCensusData.csv",
    "CHICAGO_CRIME_DATA": "ChicagoCrimeData.csv",
    "CHICAGO_PUBLIC_SCHOOLS": "ChicagoPublicSchools.csv",
}


def load(conn, data_dir):
    for table, file in FILES.items():
        df = pd.read_csv(data_dir / file)
        df.to_sql(table, conn, if_exists="replace", index=False)
        print(f"loaded {table}: {len(df)} rows")


def statements(sql_file):
    """Split a .sql file into statements, dropping comment lines."""
    body = "\n".join(l for l in sql_file.read_text().splitlines() if not l.strip().startswith("--"))
    return [s.strip() for s in body.split(";") if s.strip()]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", type=Path, default=ROOT / "data/sample")
    p.add_argument("--db", default=":memory:")
    args = p.parse_args()
    conn = sqlite3.connect(args.db)
    load(conn, args.data)
    for f in ("01_chicago_queries.sql", "02_view.sql"):
        for stmt in statements(ROOT / "sql" / f):
            if stmt.upper().startswith(("SELECT", "WITH")):
                print("\n" + stmt.splitlines()[0][:80] + " ...")
                print(pd.read_sql(stmt, conn).head(10).to_string(index=False))
            else:
                conn.execute(stmt)
    conn.close()


if __name__ == "__main__":
    main()
