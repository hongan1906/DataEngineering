# Course 4 — Introduction to Relational Databases (RDBMS): theory review

## 1. Relational model
- Data is stored in **tables** (relations) of **rows** (tuples) and **columns** (attributes).
- Each column has a **data type** and a **domain** (allowed values).
- **Primary key (PK)**: uniquely identifies a row; not null.
- **Foreign key (FK)**: column referencing a PK in another table; enforces **referential integrity**.
- **Candidate key**, **composite key** (PK of several columns), **surrogate key** (artificial ID) vs **natural key** (business value like email).

## 2. Information model vs data model
- **Information model**: conceptual, for business people (what entities exist and how they relate).
- **Data model**: logical/physical, for implementation (tables, columns, types, keys).

## 3. Entity-Relationship (ER) modelling
- **Entity** → becomes a table; **attribute** → column; **relationship** → foreign key or bridge table.
- Cardinality:
  - **1:1** — e.g. employee ↔ badge (FK with unique constraint).
  - **1:N** — e.g. supplier → purchase orders (FK on the "many" side).
  - **N:M** — e.g. products ↔ orders (needs an **associative/junction table**, e.g. `order_items`).
- ERD notations: Crow's foot is most common.

## 4. Normalization
Goal: remove redundancy and update anomalies.
| Normal form | Rule (short) |
|---|---|
| **1NF** | Atomic values, no repeating groups, each row unique |
| **2NF** | 1NF + every non-key column depends on the **whole** PK (no partial dependency) |
| **3NF** | 2NF + no non-key column depends on another non-key column (no transitive dependency) |
- OLTP databases are usually normalized (3NF); warehouses are **denormalized** on purpose for read speed.

## 5. Constraints
- `NOT NULL`, `UNIQUE`, `PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, `DEFAULT`.
- **Entity integrity** (PK not null/unique), **referential integrity** (FK must match a PK), **domain integrity** (valid values).

## 6. SQL categories
| Category | Statements |
|---|---|
| **DDL** (define) | `CREATE`, `ALTER`, `DROP`, `TRUNCATE` |
| **DML** (manipulate) | `INSERT`, `UPDATE`, `DELETE`, `SELECT` |
| **DCL** (control) | `GRANT`, `REVOKE` |
| **TCL** (transactions) | `COMMIT`, `ROLLBACK`, `SAVEPOINT` |

`DELETE` removes chosen rows (logged, can roll back); `TRUNCATE` empties the table fast; `DROP` removes the table itself.

## 7. Products in the course
| RDBMS | Notes |
|---|---|
| **MySQL** | Open source, popular for web; tools: phpMyAdmin, MySQL CLI |
| **PostgreSQL** | Open source, standards-compliant, extensible; tools: pgAdmin, psql |
| **IBM Db2** | Enterprise, cloud service on IBM Cloud |
| SQLite | File-based, embedded |

Cloud databases can be **DBaaS** (managed service: patching, backups done for you).

## 8. Loading data
- GUI import (phpMyAdmin, pgAdmin), `LOAD DATA INFILE` (MySQL), `COPY` / `\copy` (PostgreSQL), `mysqlimport`.
- Load **parent tables before child tables** because of foreign keys.

## 9. Views
- A **view** is a saved query presented as a virtual table: simplifies queries, hides columns (security).
- A **materialized view** stores the result physically (faster, needs refresh).

## Course project
**Coffee franchise (Coffee shop) database**: design an ERD for sales, staff, products and customers in pgAdmin, normalize the source spreadsheet into tables with keys, load the data, create views, and export to Db2/MySQL.

## Interview questions
1. **PK vs FK?** PK identifies a row in its table; FK points to a PK elsewhere and enforces integrity.
2. **Explain 1NF, 2NF, 3NF** with an order/order-line example.
3. **How do you model many-to-many?** With a junction table holding both FKs (composite PK).
4. **DELETE vs TRUNCATE vs DROP?** See section 6.
5. **Why denormalize in a warehouse?** Fewer joins, faster aggregations; data is mostly read, not updated.
