# Python ETL: world's largest banks + multi-format ETL

Projects for *Python Project for Data Engineering*, IBM / Coursera.

> **Note:** I rebuilt this code after finishing the course, because the lab environment wasn't saved. It follows the course brief and is tested, but it is not the file I submitted for grading. My graded score was 75% (AI-graded option).

## 1. Final project: largest banks (`banks_project.py`)

**Goal:** build an ETL job that collects the top 10 banks by market capitalisation from a web page, converts the values to other currencies, and stores the result for querying.

```
web page (HTML table) ─► extract ─► transform (USD → GBP/EUR/INR) ─► CSV + SQLite ─► SQL queries
                                   every step logged to code_log.txt
```

| Step | Function | Details |
|---|---|---|
| Extract | `extract()` | BeautifulSoup finds the table whose header mentions "Market cap"; keeps `Name`, `MC_USD_Billion` |
| Transform | `transform()` | Multiplies by the rates in `exchange_rate.csv`, rounded to 2 decimals |
| Load | `load_to_csv()`, `load_to_db()` | `output/Largest_banks_data.csv` and table `Largest_banks` in `output/Banks.db` |
| Query | `run_query()` | All rows · average market cap in GBP · first 5 bank names |
| Log | `log_progress()` | `<timestamp> : <message>` per phase |

```bash
pip install -r requirements.txt
python banks_project.py                                   # live, archived Wikipedia page
python banks_project.py --html data/sample/banks.html     # offline sample (made-up banks)
```

## 2. ETL lab: CSV + JSON + XML (`etl_code.py`)

Reads every CSV, JSON-lines and XML file in a folder, converts height (inches → m) and weight (lb → kg), writes `output/transformed_data.csv` and a phase log.

```bash
python etl_code.py data/sample/people
```

## Tests
```bash
pytest -q        # extraction, currency maths, SQLite load, multi-format combine
```

## What I learned
- Splitting ETL into small functions makes each step testable and later maps one-to-one onto Airflow tasks.
- Scrapers break when pages change: I match the table by its header text, not by position, and fail loudly when it isn't found.
- `if_exists="replace"` rebuilds the table on every run. That's fine for a snapshot like this one, but wrong for incremental loads.
