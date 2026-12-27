import os
import shutil
import subprocess
import sys
from pathlib import Path

import duckdb
import pytest

ROOT = Path(__file__).resolve().parents[1]


def test_dbt_build_and_report(db, tmp_path):
    """Runs all models, data tests and the unit test, then the report, on the fake data."""
    dbt = shutil.which("dbt", path=f"{Path(sys.executable).parent}{os.pathsep}{os.environ['PATH']}")
    if not dbt:
        pytest.skip("dbt is not installed")
    r = subprocess.run(
        [dbt, "build", "--profiles-dir", ".", "--target-path", str(tmp_path / "target"), "--log-path", str(tmp_path)],
        cwd=ROOT / "dbt", env={**os.environ, "PORT_CALLS_DB": str(db)}, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout[-3000:]

    con = duckdb.connect(str(db), read_only=True)
    con.execute("set schema = 'port_calls'")
    assert con.execute("select count(*) from fct_port_arrivals").fetchone()[0] == 864
    # The second year must find its month one year earlier.
    assert con.execute("""select count(*) from mart_delay_trend_monthly
        where vessel_group = 'All vessels' and late_rate_pct_year_before is not null""").fetchone()[0] == 12
    con.close()

    subprocess.run([sys.executable, "reports/make_report.py", "--db", str(db), "--out", str(tmp_path / "r"),
                    "--exports", str(tmp_path / "e"), "--min-arrivals", "10"], cwd=ROOT, check=True)
    assert "864 arrivals" in (tmp_path / "r" / "results.md").read_text()
    assert len(list((tmp_path / "e").glob("*.csv"))) == 7
