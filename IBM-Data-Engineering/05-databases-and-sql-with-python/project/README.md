# Chicago Socioeconomic, Crime and School Data — SQL Analysis

Final assignment for *Databases and SQL for Data Science with Python*, IBM / Coursera.

> **Note:** I rebuilt this code after finishing the course, because the lab notebook wasn't saved. The course graded this assignment through a quiz on the query results (85%), so this is the SQL behind those answers, written again and tested. The `data/sample` files are **made up** and only have the shape of the real tables.

## Data
Three tables from the City of Chicago open-data portal (the course provides cleaned CSVs):

| Table | One row per | Key columns |
|---|---|---|
| `CENSUS_DATA` | community area | per-capita income, % below poverty, hardship index |
| `CHICAGO_CRIME_DATA` | reported crime | case number, primary type, description, location, community area |
| `CHICAGO_PUBLIC_SCHOOLS` | school | school type, safety score, leaders score, community area |

All three share `COMMUNITY_AREA_NUMBER`, which is used for joins and sub-queries.

## Files
| File | Contents |
|---|---|
| [`sql/01_chicago_queries.sql`](sql/01_chicago_queries.sql) | 12 questions: counts, filters, `LIKE`, `DISTINCT`, `GROUP BY`, `ORDER BY … LIMIT`, sub-queries, inner and left joins |
| [`sql/02_view.sql`](sql/02_view.sql) | `SCHOOL_INFO` view with renamed columns |
| [`sql/03_stored_procedure_mysql.sql`](sql/03_stored_procedure_mysql.sql) | `UPDATE_LEADERS_SCORE` stored procedure with a transaction, `ROLLBACK` on invalid input, `COMMIT` otherwise |
| [`scripts/run_queries.py`](scripts/run_queries.py) | Loads the CSVs into SQLite with pandas and runs every query |

## Run
```bash
pip install -r requirements.txt
python scripts/run_queries.py                    # sample data
python scripts/run_queries.py --data data/full   # put the real CSVs in data/full
```
The procedure file is MySQL syntax (run it in MySQL / phpMyAdmin). I haven't tested it here because there's no MySQL server in my setup. The queries and the view are tested in SQLite.

In Jupyter, the course style also works:
```python
%load_ext sql
%sql sqlite:///FinalDB.db
%sql SELECT COUNT(*) FROM CHICAGO_CRIME_DATA
```

## What I learned
- Sub-queries can replace joins (questions 9–10), but joins are easier to read when you need columns from both tables.
- A `LEFT JOIN` keeps schools even when the census has no matching area. An inner join would silently drop them.
- Wrapping several `UPDATE`s in a transaction means invalid input leaves no half-done changes.
