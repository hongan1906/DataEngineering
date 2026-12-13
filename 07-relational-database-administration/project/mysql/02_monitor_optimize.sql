-- MySQL: monitoring and query optimisation
USE sales_ops;

-- Who is connected and what is running
SHOW PROCESSLIST;
SHOW GLOBAL STATUS LIKE 'Threads_connected';
SHOW GLOBAL STATUS LIKE 'Slow_queries';

-- Turn on the slow-query log (queries over 1 s)
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 1;

-- Before: full table scan (type = ALL)
EXPLAIN SELECT * FROM sales_data WHERE timestamp >= '2026-01-01';

-- Index the column reports filter on
CREATE INDEX idx_sales_timestamp ON sales_data (timestamp);

-- After: range scan on the index (type = range, key = idx_sales_timestamp)
EXPLAIN SELECT * FROM sales_data WHERE timestamp >= '2026-01-01';
SHOW INDEX FROM sales_data;

-- Reclaim space / refresh statistics after big deletes
OPTIMIZE TABLE sales_data;
ANALYZE TABLE sales_data;
