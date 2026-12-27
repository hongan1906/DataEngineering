# Finnish port call delays

**Which Finnish ports and vessel types arrive late, and is it getting worse?**

A data pipeline on real open data: port calls from Fintraffic's Digitraffic API, January 2024 to December 2026.
Built with **Python, Airflow, PySpark on Databricks, dbt, DuckDB and Power BI**.

> **Why this question?** I have 5+ years in replenishment, supply planning and purchasing (Schneider Electric, KONE,
> Mitsubishi Logisnext). Those jobs depend on goods arriving when expected. This project measures how far estimates can be trusted.

## Findings

87,040 arrivals, 1 January 2024 to 26 December 2026. Late = more than 60 minutes after the last estimate.

1. **About one cargo ship in five is late** (21.3%). Ferries and ro-ro ships almost never are (0.6%).
2. **Kokkola stands out:** 49.2% of cargo arrivals are late, against 21.5% in Kotka, the busiest cargo port in the ranking.
   This may partly come from how arrival times are recorded there, so it needs a check before anyone acts on it.
3. **It is not getting worse.** Late cargo ships: 22.2% in 2024, 20.4% in 2025, 21.2% in 2026. The peaks are in winter
   (January 2024, February 2026).
4. **Fresh estimates are better.** 10.0% late when the estimate was updated under 6 hours before arrival, 25.7% when it was 1–3 days old.

![Power BI dashboard](powerbi/dashboard.png)

All tables and charts: **[reports/results.md](reports/results.md)**

### Status

- [x] Download, Silver, dbt models, tests and report (DuckDB)
- [x] PySpark transformations and dbt models tested on local Spark
- [x] Full results, January 2024 to 26 December 2026
- [x] Notebook and dbt job run in a Databricks workspace
- [x] [Power BI dashboard](powerbi/)

## How it works

```mermaid
flowchart LR
    API[Digitraffic API] -->|one JSON file per day| RAW[(Bronze: raw files)]
    RAW -->|Python| DUCK[(Silver in DuckDB)]
    RAW -->|PySpark| DBX[(Silver in Databricks)]
    DUCK --> DBT{{dbt: 11 models + tests}}
    DBX --> DBT
    DBT --> GOLD[(Gold: facts, dimensions, KPI marts)]
    GOLD --> REP[Charts and results.md]
    GOLD --> PBI[Power BI]
    AF([Airflow: monthly backfill]) -.-> RAW & DUCK & DBT & REP
```

There are two ways to run it: **locally with DuckDB** (free, no account), or on **Databricks**. Both use the same dbt models.

| Folder | What is in it |
|---|---|
| `ingest/` | Download with retries and restart, load to DuckDB, upload to Databricks |
| `databricks/` | Notebook (Bronze and Silver Delta tables) and the PySpark transformations |
| `dbt/` | Staging, intermediate and mart models, data tests, one unit test |
| `airflow/dags/` | Monthly DAG with catch-up from January 2024 |
| `reports/` | Script that makes the charts and `results.md` |
| `powerbi/` | Dashboard (`.pbix`), picture, data model and DAX measures |
| `tests/` | Tests on small fake data |

## Data model

| Model | One row per | Used for |
|---|---|---|
| `fct_port_arrivals` | port call that has arrived | delay, late yes/no, why a delay cannot be measured |
| `dim_port`, `dim_vessel_type` | port / vessel type | names and vessel groups |
| `mart_port_delays_monthly` | port, vessel group and month | which ports are late |
| `mart_vessel_type_delays_yearly` | vessel type and year | which vessel types are late |
| `mart_delay_trend_monthly` | vessel group and month | same month a year before: winter against winter |
| `mart_eta_age` | vessel group and age of the estimate | is an old estimate worse than a fresh one |

**Late** = the ship arrived more than 60 minutes after its last estimated arrival. Change it with the dbt variable `late_after_minutes`.

## Run it locally

```bash
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt

python -m ingest.download --start 2025-01-01 --end 2025-01-07    # try one week first
python -m ingest.load_duckdb
cd dbt && dbt build --profiles-dir . && cd ..
python reports/make_report.py --min-arrivals 10
```

For the full period use `--start 2024-01-01 --end 2026-12-31` (at least 20 minutes, it waits one second per day of data)
and run the report without `--min-arrivals`.

**Airflow** (Linux, macOS or WSL): install Airflow 3 in the same environment, set `PORT_CALLS_HOME` to this folder and
`AIRFLOW__CORE__DAGS_FOLDER` to `airflow/dags`, then run `airflow standalone` and switch the DAG on.

## Run it on Databricks

1. Add this repo as a **Git folder** and open `databricks/01_bronze_silver.py`. Run the first cell: it creates the schemas and the volume.
2. Download `port-calls-raw-and-exports` from the latest full run in GitHub Actions and upload the zip to the volume
   `workspace.port_calls_bronze.raw` (Catalog).
3. Run the rest of the notebook. It unpacks the zip and builds the Bronze and Silver tables.
4. Create a **Job** with a **dbt** task: source Workspace, project directory `finnish-port-call-delays/dbt`, one command
   `dbt build`, catalog `workspace`, schema `port_calls`. Run `CREATE SCHEMA IF NOT EXISTS workspace.port_calls` first if the
   schema is not in the list. No access token is needed.

## Decisions

- **Raw files are kept untouched.** The API version used here stops getting new data at the end of 2026 and will be removed
  after 1 July 2027. With the raw files everything can be rebuilt.
- **Estimates changed after arrival are left out.** Otherwise a late ship looks on time.
- **Not every delay is a delay.** Differences over 72 hours are treated as wrong dates. `delay_status` shows the reason for
  every row, and the report shows how much data was used.
- **Cargo ships are compared separately.** Ferries and ro-ro ships follow a timetable and are almost never late, so mixing them in
  makes ferry ports look better and hides the cargo delays.
- **The first arrival counts.** A ship can move between areas of the same port, and that is not a new arrival.
- **Full rebuild instead of incremental.** The data is small, so a simple rebuild is safer.

## Limitations

- The API gives only the **last** estimate. A ship that reports its delay just before arrival looks on time, so real delays are higher.
- When the actual time equals the estimate to the minute, the planned time may have been copied. The report shows this share.
- A late arrival has many causes (weather, ice, the previous port). The data does not say which one.

## Tests

`pytest` checks the download (retries, restart), that **DuckDB and Spark build identical Silver tables**, the DAG order,
and a complete run on fake data. dbt adds data tests, a unit test for the delay rules and a check that no arrival is lost.
GitHub Actions runs this on every change and also downloads one real week from the API.

## Source

Fintraffic / [digitraffic.fi](https://www.digitraffic.fi/en/marine-traffic/), licence [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

**An Truong** · Helsinki · supply chain and data
