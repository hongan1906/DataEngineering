"""ETL lab: combine CSV, JSON and XML files of people into one clean CSV.

Extract  - read every *.csv, *.json (one object per line) and *.xml file in a folder
Transform - height inches -> metres, weight pounds -> kilograms (2 decimals)
Load     - write transformed_data.csv; log each phase with a timestamp

Usage:  python etl_code.py data/sample/people
"""
from __future__ import annotations

import sys
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path

import pandas as pd

COLUMNS = ["name", "height", "weight"]


def log_progress(message: str, log_file: Path) -> None:
    stamp = datetime.now().strftime("%Y-%h-%d-%H:%M:%S")
    with log_file.open("a") as f:
        f.write(f"{stamp},{message}\n")


def extract_from_csv(path: Path) -> pd.DataFrame:
    return pd.read_csv(path)


def extract_from_json(path: Path) -> pd.DataFrame:
    return pd.read_json(path, lines=True)


def extract_from_xml(path: Path) -> pd.DataFrame:
    rows = []
    for person in ET.parse(path).getroot():
        rows.append({
            "name": person.find("name").text,
            "height": float(person.find("height").text),
            "weight": float(person.find("weight").text),
        })
    return pd.DataFrame(rows, columns=COLUMNS)


def extract(folder: Path, target: Path) -> pd.DataFrame:
    readers = {".csv": extract_from_csv, ".json": extract_from_json, ".xml": extract_from_xml}
    frames = [readers[p.suffix](p) for p in sorted(folder.iterdir())
              if p.suffix in readers and p.resolve() != target.resolve()]
    return pd.concat(frames, ignore_index=True)[COLUMNS]


def transform(df: pd.DataFrame) -> pd.DataFrame:
    out = df.copy()
    out["height"] = (out["height"] * 0.0254).round(2)
    out["weight"] = (out["weight"] * 0.45359237).round(2)
    return out


def load(df: pd.DataFrame, target: Path) -> None:
    df.to_csv(target, index=False)


def main(folder: Path) -> None:
    out_dir = Path("output")
    out_dir.mkdir(exist_ok=True)
    target, log_file = out_dir / "transformed_data.csv", out_dir / "log_file.txt"

    log_progress("ETL Job Started", log_file)
    log_progress("Extract phase Started", log_file)
    data = extract(folder, target)
    log_progress(f"Extract phase Ended ({len(data)} rows)", log_file)
    log_progress("Transform phase Started", log_file)
    data = transform(data)
    log_progress("Transform phase Ended", log_file)
    log_progress("Load phase Started", log_file)
    load(data, target)
    log_progress("Load phase Ended", log_file)
    log_progress("ETL Job Ended", log_file)
    print(data)


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "data/sample/people"))
