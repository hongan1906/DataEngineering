# Course 5 — SQL + Python cheat sheet

## SELECT basics
```sql
SELECT DISTINCT country FROM customers;
SELECT name, price FROM products WHERE price BETWEEN 10 AND 50 ORDER BY price DESC LIMIT 5;
SELECT * FROM products WHERE name LIKE 'Lap%' AND category IN ('PC', 'Laptop');
SELECT * FROM orders WHERE shipped_date IS NULL;
SELECT name AS product_name FROM products;          -- alias
```

## Aggregation
```sql
SELECT category, COUNT(*) AS n, ROUND(AVG(price), 2) AS avg_price
FROM products
WHERE active = 1
GROUP BY category
HAVING COUNT(*) > 10
ORDER BY n DESC;
```

## CASE
```sql
SELECT po_id,
       CASE WHEN delay_days <= 0 THEN 'on time'
            WHEN delay_days <= 7 THEN 'late'
            ELSE 'very late' END AS delivery_status
FROM deliveries;
```

## Sub-queries and CTEs
```sql
SELECT * FROM employees WHERE salary > (SELECT AVG(salary) FROM employees);

SELECT * FROM schools
WHERE community_area_number IN (SELECT community_area_number FROM census WHERE hardship_index > 90);

WITH late AS (SELECT supplier_id, COUNT(*) AS n FROM deliveries WHERE delay_days > 0 GROUP BY supplier_id)
SELECT s.name, l.n FROM late l JOIN suppliers s USING (supplier_id) ORDER BY l.n DESC;
```

## Joins
```sql
SELECT o.order_id, c.name
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id;

SELECT c.name, o.order_id            -- customers with no orders too
FROM customers c LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

SELECT e.name, m.name AS manager     -- self join
FROM employees e LEFT JOIN employees m ON e.manager_id = m.emp_id;
```

## Views, procedures, transactions
```sql
CREATE VIEW v_open_orders AS SELECT * FROM orders WHERE status = 'open';

-- MySQL stored procedure
DELIMITER //
CREATE PROCEDURE update_leaders_score(IN in_school_id INT, IN in_score INT)
BEGIN
  UPDATE schools SET leaders_score = in_score WHERE school_id = in_school_id;
END //
DELIMITER ;
CALL update_leaders_score(610038, 50);

START TRANSACTION;
UPDATE accounts SET balance = balance - 100 WHERE id = 1;
UPDATE accounts SET balance = balance + 100 WHERE id = 2;
COMMIT;      -- or ROLLBACK;
```

## Python DB-API
```python
import sqlite3
conn = sqlite3.connect("chicago.db")
cur = conn.cursor()
cur.execute("SELECT COUNT(*) FROM crime WHERE primary_type = ?", ("THEFT",))  # parameterised
print(cur.fetchone()[0])
conn.commit(); conn.close()
```

## pandas + SQL
```python
import pandas as pd
df = pd.read_csv("ChicagoCensusData.csv")
df.to_sql("census", conn, if_exists="replace", index=False)
pd.read_sql("SELECT * FROM census LIMIT 5", conn)
```

## Jupyter SQL magic
```python
%load_ext sql
%sql sqlite:///chicago.db
%sql SELECT COUNT(*) FROM crime;
%%sql
SELECT community_area_name FROM census ORDER BY per_capita_income LIMIT 5;
```
