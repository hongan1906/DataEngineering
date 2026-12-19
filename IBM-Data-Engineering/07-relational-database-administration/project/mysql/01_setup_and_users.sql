-- MySQL: database, data load check, roles and users with least privilege
CREATE DATABASE IF NOT EXISTS sales_ops;
USE sales_ops;

CREATE TABLE IF NOT EXISTS sales_data (
    rowid        INT PRIMARY KEY,
    product_id   INT NOT NULL,
    customer_id  INT NOT NULL,
    price        DECIMAL(10,2) NOT NULL,
    quantity     INT NOT NULL,
    timestamp    DATETIME NOT NULL
) ENGINE = InnoDB;

-- Storage engine and size check
SELECT table_name, engine, table_rows,
       ROUND((data_length + index_length) / 1024 / 1024, 2) AS size_mb
FROM information_schema.tables
WHERE table_schema = 'sales_ops';

-- Roles: read-only analysts, read-write application
CREATE ROLE IF NOT EXISTS sales_reader, sales_writer;
GRANT SELECT ON sales_ops.* TO sales_reader;
GRANT SELECT, INSERT, UPDATE, DELETE ON sales_ops.* TO sales_writer;

CREATE USER IF NOT EXISTS 'analyst'@'%'  IDENTIFIED BY 'change-me-analyst';
CREATE USER IF NOT EXISTS 'app_user'@'%' IDENTIFIED BY 'change-me-app';
GRANT sales_reader TO 'analyst'@'%';
GRANT sales_writer TO 'app_user'@'%';
SET DEFAULT ROLE ALL TO 'analyst'@'%', 'app_user'@'%';

SHOW GRANTS FOR 'analyst'@'%';
