import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "databricks"), str(ROOT / "tests")]


@pytest.fixture(scope="session")
def raw(tmp_path_factory):
    import sample_data

    d = tmp_path_factory.mktemp("raw")
    sample_data.make(d)
    return d


@pytest.fixture(scope="session")
def db(raw, tmp_path_factory):
    from ingest.load_duckdb import load

    path = tmp_path_factory.mktemp("db") / "warehouse.duckdb"
    load(raw, path)
    return path
