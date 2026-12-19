# Course 15 — Prompt templates for data engineering

Copy, fill in the `<...>` parts, and always verify the output by running it.

## Write SQL
```text
You are a senior data engineer. Database: PostgreSQL 16.
Tables:
  orders(order_id INT PK, customer_id INT, order_date DATE, amount NUMERIC)
  customers(customer_id INT PK, country TEXT)
Write a query that returns total amount per country per month in 2026,
sorted by month then amount descending. Explain any assumptions.
```

## Optimise / explain a query
```text
Here is a slow PostgreSQL query and its EXPLAIN ANALYZE output:
<query>
<plan>
Explain in plain words why it is slow and suggest indexes or rewrites. Don't change the result.
```

## Translate between dialects
```text
Convert this MySQL query to Db2 SQL. Point out functions that behave differently.
<query>
```

## Design a schema
```text
Business: <describe process, e.g. purchase orders from suppliers to 3 plants>.
Reports needed: <spend by supplier/month, on-time delivery %>.
Propose a star schema: grain, fact table with measures, dimensions with attributes.
Output as PostgreSQL DDL.
```

## Generate synthetic data
```text
Generate a Python script using pandas and numpy (seed 42) that creates 1,000 rows of
synthetic purchase orders with columns: po_id, supplier_id (1-50), order_date (2025),
promised_date (order_date + 7-30 days), delivered_date (around promised, 15% late), amount (log-normal).
No real company or person names. Save to purchase_orders.csv.
```

## Build pipeline code
```text
Write an Airflow 2.10 DAG (Python) named <dag_id> that runs daily with catchup disabled:
1) download <url> with curl, 2) keep columns 1,3,5 with cut, 3) load into PostgreSQL table <t> with psql \copy.
Use BashOperator, retries=1, and read the connection string from an environment variable.
```

## Data quality rules
```text
Here are column names and 20 sample rows: <rows>.
Suggest data-quality checks (nulls, ranges, uniqueness, referential, formats) as SQL queries that return failing rows.
```

## Documentation
```text
Write a data dictionary in Markdown for these tables: <DDL>.
For each column: description, type, example, allowed values, source.
```

## Verification checklist
- [ ] Does the code run without errors?
- [ ] Do column/table names exist in my schema?
- [ ] Do results match a number I know (row count, total)?
- [ ] No credentials or personal data in the prompt?
- [ ] Is the generated code safe (parameterised SQL, no hard-coded secrets)?
