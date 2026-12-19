"""ETL: the world's largest banks by market capitalisation.

Extract  - read the market-cap table from a web page (or a saved HTML file)
Transform - add market cap in GBP, EUR and INR using an exchange-rate CSV
Load     - save to CSV and to an SQLite table, then run a few queries
Every step writes a timestamped line to a log file.

Usage:
    python banks_project.py                                  # live page (archived Wikipedia)
    python banks_project.py --html data/sample/banks.html    # offline, saved page
"""
from __future__ import annotations

import argparse
import sqlite3
from datetime import datetime
from io import StringIO
from pathlib import Path

import pandas as pd
import requests
from bs4 import BeautifulSoup

URL = ("https://web.archive.org/web/20230908091635/"
       "https://en.wikipedia.org/wiki/List_of_largest_banks")
EXCHANGE_CSV = Path("data/sample/exchange_rate.csv")
OUT_CSV = Path("output/Largest_banks_data.csv")
DB_PATH = Path("output/Banks.db")
TABLE = "Largest_banks"
LOG_FILE = Path("output/code_log.txt")
TABLE_COLUMNS = ["Name", "MC_USD_Billion"]


def log_progress(message: str) -> None:
    """Append '<timestamp> : <message>' to the log file."""
    LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
    stamp = datetime.now().strftime("%Y-%h-%d-%H:%M:%S")
    with LOG_FILE.open("a") as f:
        f.write(f"{stamp} : {message}\n")


def get_html(url: str | None, html_file: Path | None) -> str:
    if html_file:
        return html_file.read_text(encoding="utf-8")
    response = requests.get(url, timeout=30)
    response.raise_for_status()
    return response.text


def extract(html: str, table_columns: list[str]) -> pd.DataFrame:
    """Return Name and market cap (USD billion) from the 'By market capitalization' table.

    The table is the first <table> whose header mentions 'Market cap'.
    """
    soup = BeautifulSoup(html, "html.parser")
    for table in soup.find_all("table"):
        header = table.find("tr").get_text(" ", strip=True).lower()
        if "market cap" not in header:
            continue
        records = []
        for row in table.find_all("tr")[1:]:
            cells = row.find_all("td")
            if len(cells) < 3:
                continue
            name = cells[1].get_text(" ", strip=True)
            value = cells[2].get_text(strip=True).replace(",", "").rstrip("\n")
            records.append({table_columns[0]: name, table_columns[1]: float(value)})
        if records:
            return pd.DataFrame(records, columns=table_columns)
    raise ValueError("No market-capitalisation table found on the page")


def transform(df: pd.DataFrame, exchange_csv: Path) -> pd.DataFrame:
    """Add MC_GBP_Billion, MC_EUR_Billion, MC_INR_Billion rounded to 2 decimals."""
    rates = pd.read_csv(exchange_csv).set_index("Currency")["Rate"].to_dict()
    out = df.copy()
    for currency in ("GBP", "EUR", "INR"):
        out[f"MC_{currency}_Billion"] = (out["MC_USD_Billion"] * rates[currency]).round(2)
    return out


def load_to_csv(df: pd.DataFrame, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(path, index=False)


def load_to_db(df: pd.DataFrame, conn: sqlite3.Connection, table: str) -> None:
    df.to_sql(table, conn, if_exists="replace", index=False)


def run_query(statement: str, conn: sqlite3.Connection) -> pd.DataFrame:
    print(statement)
    result = pd.read_sql(statement, conn)
    print(result, "\n")
    return result


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--url", default=URL)
    parser.add_argument("--html", type=Path, help="read a saved HTML file instead of the URL")
    parser.add_argument("--rates", type=Path, default=EXCHANGE_CSV)
    args = parser.parse_args()

    log_progress("Preliminaries complete. Initiating ETL process")
    df = extract(get_html(args.url, args.html), TABLE_COLUMNS)
    log_progress("Data extraction complete. Initiating Transformation process")
    df = transform(df, args.rates)
    log_progress("Data transformation complete. Initiating Loading process")
    load_to_csv(df, OUT_CSV)
    log_progress("Data saved to CSV file")

    with sqlite3.connect(DB_PATH) as conn:
        log_progress("SQL Connection initiated")
        load_to_db(df, conn, TABLE)
        log_progress("Data loaded to Database as a table, Executing queries")
        run_query(f"SELECT * FROM {TABLE}", conn)
        run_query(f"SELECT AVG(MC_GBP_Billion) AS avg_mc_gbp FROM {TABLE}", conn)
        run_query(f"SELECT Name FROM {TABLE} LIMIT 5", conn)
        log_progress("Process Complete")
    log_progress("Server Connection closed")


if __name__ == "__main__":
    main()
