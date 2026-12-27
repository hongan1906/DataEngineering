"""Monthly DAG: download port calls -> Silver -> dbt build (models + tests) -> report.

The old API version stops getting new data at the end of 2026, so the DAG backfills
January 2024 to December 2026, one month per run. Set PORT_CALLS_HOME to the project folder.
"""
import os
import subprocess
import sys
from datetime import datetime, timedelta

from airflow.sdk import dag, get_current_context, task

HOME = os.environ.get("PORT_CALLS_HOME", os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))


def run(*cmd, cwd=HOME):
    subprocess.run(cmd, cwd=cwd, check=True, env={**os.environ, "PORT_CALLS_DB": f"{HOME}/warehouse.duckdb"})


@dag(
    schedule="@monthly",
    start_date=datetime(2024, 1, 1),
    end_date=datetime(2026, 12, 1),
    catchup=True,
    max_active_runs=1,  # DuckDB allows one writer at a time
    default_args={"retries": 2, "retry_delay": timedelta(minutes=5)},
    tags=["portfolio", "shipping"],
)
def finnish_port_calls():
    @task(execution_timeout=timedelta(minutes=30))
    def download():
        c = get_current_context()
        start, end = c["data_interval_start"], c["data_interval_end"] - timedelta(days=1)
        run(sys.executable, "-m", "ingest.download", "--start", f"{start:%Y-%m-%d}", "--end", f"{end:%Y-%m-%d}")

    @task
    def load_silver():
        run(sys.executable, "-m", "ingest.load_duckdb")

    @task(retries=0)  # a failed data test is not fixed by trying again
    def dbt_build():
        run("dbt", "build", "--profiles-dir", ".", cwd=f"{HOME}/dbt")

    @task
    def report():
        run(sys.executable, "reports/make_report.py")

    download() >> load_silver() >> dbt_build() >> report()


finnish_port_calls()
