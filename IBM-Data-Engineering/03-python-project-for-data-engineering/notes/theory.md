# Course 3 — Python Project for Data Engineering: theory review

## 1. ETL in Python — the pattern
1. **Extract**: read source files (CSV, JSON, XML) or scrape a web page / call an API.
2. **Transform**: clean, convert units, rename columns, round, derive new fields.
3. **Load**: write to a target — a CSV file and/or a database (SQLite in the course).
4. **Log**: write a timestamped line at the start/end of each phase so you can see what ran and when.

The course builds this twice:
- **ETL lab**: combine many CSV/JSON/XML files of people (height, weight) → convert inches→m, pounds→kg → `transformed_data.csv`, with a `log_file.txt`.
- **Final project**: scrape a Wikipedia table of the **largest banks** (market cap in USD) → add GBP, EUR, INR columns using an exchange-rate CSV → save to CSV and an SQLite table → run SQL queries.

## 2. Why separate functions per step
- Each step is testable on its own and re-usable.
- A failure is easy to locate (the log shows which phase broke).
- The same structure later becomes tasks in an Airflow DAG (course 8).

## 3. Web scraping essentials
- HTML is a tree: `<table>` → `<tbody>` → `<tr>` (row) → `<td>` (cell).
- `requests.get(url).text` gets the HTML; **BeautifulSoup** parses it; or `pandas.read_html` grabs tables directly.
- Be robust: tables move between page versions, so select by position/headers carefully and check row counts.
- Use **archived** page URLs (as the course does) so the result is reproducible.
- Respect the site's terms and robots.txt; don't hammer it with requests.

## 4. Reading multiple formats
| Format | Read with | Gotcha |
|---|---|---|
| CSV | `pd.read_csv` | delimiter, header row, encoding |
| JSON | `pd.read_json(path, lines=True)` | `lines=True` for one object per line |
| XML | `xml.etree.ElementTree` or `pd.read_xml` | iterate child elements |

## 5. Loading to a database
- **SQLite**: file-based database bundled with Python (`sqlite3`), no server needed.
- `df.to_sql(table, conn, if_exists="replace", index=False)` writes a DataFrame; `pd.read_sql(query, conn)` runs a query.
- `if_exists`: `fail`, `replace`, `append` — choose deliberately (replace is not incremental).

## 6. Logging
- Simple version: append `timestamp, message` lines to a text file.
- Better: Python's `logging` module with levels (`INFO`, `WARNING`, `ERROR`).
- Timestamp format: `datetime.now().strftime("%Y-%h-%d-%H:%M:%S")`.

## 7. Good practice that goes beyond the course
- Put the code in a `.py` module, not only a notebook; parameters (URLs, paths) at the top.
- Validate after each step (row counts, no nulls in key columns).
- Use virtual environments and `requirements.txt` for reproducibility.

## Interview questions
1. **Walk me through an ETL job you built.** (Use the banks project: source, transformation, target, logging, queries.)
2. **How do you make a scraper less fragile?** Select by headers/IDs, validate counts, fail loudly, pin a page version.
3. **Why log each ETL phase?** Debugging, auditing run times, detecting partial failures.
4. **`if_exists="replace"` vs `"append"`?** Replace rebuilds the table each run; append adds rows (risk of duplicates without a key).
