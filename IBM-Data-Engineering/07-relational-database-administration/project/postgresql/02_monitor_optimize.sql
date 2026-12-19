-- PostgreSQL: monitoring and optimisation (run in books_ops)
SELECT pid, usename, state, LEFT(query, 60) AS query FROM pg_stat_activity WHERE datname = current_database();
SELECT pg_size_pretty(pg_database_size(current_database())) AS db_size;
SELECT relname, n_live_tup, n_dead_tup, last_vacuum, last_analyze FROM pg_stat_user_tables;

-- Query plan before and after an index
EXPLAIN SELECT * FROM book WHERE author = 'B. Author';
CREATE INDEX IF NOT EXISTS idx_book_author ON book (author);
ANALYZE book;
SET enable_seqscan = off;     -- tiny table: force the planner to show the index path
EXPLAIN SELECT * FROM book WHERE author = 'B. Author';
RESET enable_seqscan;

VACUUM (ANALYZE) book;
