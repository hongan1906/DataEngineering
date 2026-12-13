# Course 5 — Databases and SQL for Data Science with Python: theory review

## 1. How a SELECT is evaluated (logical order)
`FROM` → `JOIN` → `WHERE` → `GROUP BY` → `HAVING` → `SELECT` → `DISTINCT` → `ORDER BY` → `LIMIT`

This explains common errors: you can't use a `SELECT` alias in `WHERE`, and aggregates can't go in `WHERE` (use `HAVING`).

## 2. Filtering
- `WHERE` with `=`, `<>`, `<`, `>`, `BETWEEN`, `IN`, `LIKE` (`%` any characters, `_` one character), `IS NULL`.
- `NULL` means unknown: `NULL = NULL` is not true; always use `IS NULL`.

## 3. Aggregation
- Functions: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`. `COUNT(*)` counts rows; `COUNT(col)` skips NULLs.
- `GROUP BY` makes one row per group; every selected non-aggregate column must be in `GROUP BY`.
- `WHERE` filters rows **before** grouping, `HAVING` filters groups **after**.

## 4. Built-in functions
- String: `UPPER`, `LOWER`, `LENGTH`, `SUBSTR`, `TRIM`, `CONCAT`.
- Date: `YEAR()`, `MONTH()`, `DAY()`, `CURRENT_DATE`, date arithmetic.
- `ROUND`, `CASE WHEN ... THEN ... ELSE ... END` for conditional logic.

## 5. Sub-queries
- In `WHERE`: `WHERE salary > (SELECT AVG(salary) FROM employees)`.
- In `SELECT` (scalar sub-query) or `FROM` (derived table, needs an alias).
- Alternative: **CTE** `WITH x AS (...) SELECT ...` — easier to read.

## 6. Joins
| Join | Returns |
|---|---|
| `INNER JOIN` | Only matching rows in both tables |
| `LEFT JOIN` | All left rows + matches (NULLs where no match) |
| `RIGHT JOIN` | All right rows + matches |
| `FULL OUTER JOIN` | All rows from both (not in MySQL; emulate with UNION) |
| `CROSS JOIN` | Every combination (Cartesian product) |
| Self join | Table joined to itself (e.g. employee → manager) |
- Implicit join (`FROM a, b WHERE a.id = b.id`) works but explicit `JOIN ... ON` is clearer.

## 7. Advanced SQL in the course
- **Views**, **stored procedures** (saved logic, can take parameters), **transactions** (`COMMIT`/`ROLLBACK`, ACID).

## 8. Accessing databases from Python
- Python DB-API: `connect()` → `cursor()` → `execute()` → `fetchall()` → `commit()` → `close()`.
- Drivers: `sqlite3`, `ibm_db` (Db2), `mysql.connector`, `psycopg2`.
- **pandas**: `pd.read_sql(query, conn)` returns a DataFrame; `df.to_sql()` writes one.
- **Jupyter SQL magic** (`ipython-sql`): `%load_ext sql`, `%sql sqlite:///file.db`, then `%sql SELECT ...` or `%%sql` for a whole cell.
- Always use **parameters** (`?` or `%s`) instead of building SQL with string formatting — prevents **SQL injection**.

## Course project
Queries on **Chicago public data**: census socio-economic data, crime data and public schools. Final assignment answers questions such as number of crimes, community areas with lowest per-capita income, schools with highest safety score, using joins, sub-queries, views and a stored procedure.

## Interview questions
1. **WHERE vs HAVING?** WHERE filters rows before grouping; HAVING filters aggregated groups.
2. **LEFT vs INNER join?** LEFT keeps all left rows; INNER keeps only matches.
3. **Find the second-highest salary.** `SELECT MAX(salary) FROM e WHERE salary < (SELECT MAX(salary) FROM e);` or window functions.
4. **What is SQL injection and how do you prevent it?** User input executed as SQL; use parameterised queries.
5. **COUNT(*) vs COUNT(col)?** The latter ignores NULLs.
