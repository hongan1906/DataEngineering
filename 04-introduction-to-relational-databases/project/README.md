# Coffee Shop Sales Database (PostgreSQL)

Final project for *Introduction to Relational Databases (RDBMS)*, IBM / Coursera. Graded 100% (AI-graded option).

**Task in short:** design a normalized relational database for a coffee shop chain that records sales receipts, the items on each receipt, products and their categories, and the staff working at each store. Then implement it in SQL with a reporting view and a materialized view.

## Entities and business rules

Tables: `location`, `staff`, `product_type`, `product`, `sales_transaction`, `sales_detail` (possible extensions: `customer`, `payment_method`).

- Each sales transaction is made by exactly one staff member at one store location.
- Each sales transaction has one or more line items (`sales_detail`).
- Each line item refers to exactly one product.
- Each product belongs to exactly one product type/category.
- A staff member works at one location; a location can have many staff members.

## Data model (3NF)

```
location 1 ──< staff 1 ──< sales_transaction 1 ──< sales_detail >── 1 product >── 1 product_type
    1                            >
    └────────────────────────────┘   (a transaction also records its location)
```

| Table | Primary key | Foreign keys |
|---|---|---|
| `location` | `location_id` | — |
| `staff` | `staff_id` | `location_id → location` |
| `product_type` | `product_type_id` | — |
| `product` | `product_id` | `product_type_id → product_type` |
| `sales_transaction` | `transaction_id` | `staff_id → staff`, `location_id → location` |
| `sales_detail` | `sales_detail_id` | `transaction_id → sales_transaction`, `product_id → product` |

### Relationships
| Pair | Cardinality | FK placed on |
|---|---|---|
| sales_transaction → sales_detail | one-to-many | `sales_detail.transaction_id` |
| product → sales_detail | one-to-many | `sales_detail.product_id` |
| product_type → product | one-to-many | `product.product_type_id` |
| location → staff | one-to-many | `staff.location_id` — supports the staff-by-location report |

## SQL

| File | Contents |
|---|---|
| [`sql/01_schema.sql`](sql/01_schema.sql) | `CREATE TABLE` statements with PK, FK, `NOT NULL` and `CHECK` constraints |
| [`sql/02_views.sql`](sql/02_views.sql) | `staff_locations_view` and materialized view `product_info_mview` (+ refresh) |
| [`sql/03_sample_data.sql`](sql/03_sample_data.sql) | A few made-up rows to test the schema and views |

Run it:
```bash
createdb coffee
psql -d coffee -f sql/01_schema.sql -f sql/02_views.sql -f sql/03_sample_data.sql
```
Tested on PostgreSQL 16: all objects create and both views return the expected rows.

## Design choices

- **Normalization:** `product_type` is separated from `product`, so category and type names aren't repeated on every product row. This keeps them consistent and easier to maintain.
- **Integrity:** `CHECK (quantity > 0)` on `sales_detail` stops zero or negative quantities from entering line items. Prices and totals have similar checks.

## What I'd add next
- `GENERATED ALWAYS AS IDENTITY` keys instead of manual IDs.
- A `customer` table and a `payment_method` lookup table instead of free text.
- Indexes on the foreign-key columns of `sales_detail` and `sales_transaction` for reporting joins.
