-- PostgreSQL: database objects, roles and privileges
-- Run as a superuser:  psql -d postgres -f postgresql/01_setup_and_users.sql
DROP DATABASE IF EXISTS books_ops;
CREATE DATABASE books_ops;
\connect books_ops

CREATE TABLE book (
    book_id   SERIAL PRIMARY KEY,
    title     TEXT NOT NULL,
    author    TEXT NOT NULL,
    published DATE,
    price     NUMERIC(8,2) CHECK (price >= 0)
);
INSERT INTO book (title, author, published, price) VALUES
  ('Data Pipelines Pocket Guide', 'A. Writer', '2021-02-01', 29.90),
  ('Warehouse Patterns',          'B. Author', '2019-06-15', 45.00),
  ('SQL for Operations',          'C. Person', '2023-09-30', 35.50);

-- Roles (groups) and login users
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'read_only')    THEN CREATE ROLE read_only;    END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'backup_admin') THEN CREATE ROLE backup_admin; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'analyst')      THEN CREATE ROLE analyst LOGIN PASSWORD 'change-me'; END IF;
END $$;

GRANT CONNECT ON DATABASE books_ops TO read_only, backup_admin;
GRANT USAGE ON SCHEMA public TO read_only, backup_admin;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO read_only, backup_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO read_only;
GRANT read_only TO analyst;

-- Check
SELECT grantee, privilege_type FROM information_schema.role_table_grants WHERE table_name = 'book' ORDER BY 1, 2;
