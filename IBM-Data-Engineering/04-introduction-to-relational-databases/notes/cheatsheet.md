# Course 4 — RDBMS cheat sheet (DDL, constraints, loading)

## Create tables with keys and constraints
```sql
CREATE TABLE supplier (
    supplier_id  INT PRIMARY KEY,
    name         VARCHAR(100) NOT NULL UNIQUE,
    country      CHAR(2) DEFAULT 'FI',
    rating       INT CHECK (rating BETWEEN 1 AND 5)
);

CREATE TABLE purchase_order (
    po_id        INT PRIMARY KEY,
    supplier_id  INT NOT NULL,
    order_date   DATE NOT NULL,
    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- many-to-many: junction table with composite PK
CREATE TABLE po_line (
    po_id      INT REFERENCES purchase_order(po_id),
    product_id INT REFERENCES product(product_id),
    qty        INT NOT NULL,
    PRIMARY KEY (po_id, product_id)
);
```

Auto-increment IDs: MySQL `INT AUTO_INCREMENT`, PostgreSQL `SERIAL` / `GENERATED ALWAYS AS IDENTITY`, Db2 `GENERATED ALWAYS AS IDENTITY`.

## Change structure
```sql
ALTER TABLE supplier ADD COLUMN email VARCHAR(120);
ALTER TABLE supplier DROP COLUMN email;
ALTER TABLE supplier RENAME COLUMN name TO supplier_name;      -- PostgreSQL / MySQL 8
ALTER TABLE supplier ALTER COLUMN country TYPE VARCHAR(3);     -- PostgreSQL
ALTER TABLE supplier MODIFY country VARCHAR(3);                -- MySQL
TRUNCATE TABLE po_line;
DROP TABLE IF EXISTS po_line;
```

## Insert / update / delete
```sql
INSERT INTO supplier (supplier_id, name) VALUES (1, 'Acme'), (2, 'Globex');
UPDATE supplier SET rating = 4 WHERE supplier_id = 1;
DELETE FROM supplier WHERE rating < 2;
```

## Views
```sql
CREATE VIEW open_orders AS
SELECT po_id, supplier_id, order_date FROM purchase_order WHERE order_date >= CURRENT_DATE - 30;

CREATE MATERIALIZED VIEW sales_by_month AS ...;   -- PostgreSQL
REFRESH MATERIALIZED VIEW sales_by_month;
```

## Load CSV files
```sql
-- PostgreSQL (client side, from psql)
\copy supplier FROM 'supplier.csv' WITH (FORMAT csv, HEADER true)

-- MySQL
LOAD DATA LOCAL INFILE 'supplier.csv' INTO TABLE supplier
FIELDS TERMINATED BY ',' ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 ROWS;
```

## Inspect a database
| Task | MySQL | PostgreSQL (psql) |
|---|---|---|
| List databases | `SHOW DATABASES;` | `\l` |
| Use database | `USE db;` | `\c db` |
| List tables | `SHOW TABLES;` | `\dt` |
| Describe table | `DESCRIBE t;` | `\d t` |
| Quit | `exit` | `\q` |

## Common data types
| Use | MySQL | PostgreSQL |
|---|---|---|
| Integer | `INT`, `BIGINT` | `INTEGER`, `BIGINT` |
| Money / exact | `DECIMAL(10,2)` | `NUMERIC(10,2)` |
| Text | `VARCHAR(n)`, `TEXT` | `VARCHAR(n)`, `TEXT` |
| Date / time | `DATE`, `DATETIME`, `TIMESTAMP` | `DATE`, `TIMESTAMP`, `TIMESTAMPTZ` |
| Boolean | `BOOLEAN` (= TINYINT) | `BOOLEAN` |
