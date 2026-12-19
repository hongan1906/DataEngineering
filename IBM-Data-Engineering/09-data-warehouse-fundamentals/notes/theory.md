# Course 9 — Data Warehouse Fundamentals: theory review

## 1. What a data warehouse is
- A central, **integrated**, **subject-oriented**, **time-variant**, **non-volatile** store of data for analysis and reporting (Inmon's definition).
- Combines data from many operational systems, cleaned and conformed, keeping history.
- Users: BI analysts, management reporting, data science.

## 2. Warehouse, mart, lake, lakehouse
| | Data warehouse | Data mart | Data lake |
|---|---|---|---|
| Scope | Whole company | One department/subject | Everything, raw |
| Data | Cleaned, structured | Cleaned, structured | Raw, any format |
| Schema | On write | On write | On read |
| Users | Analysts, BI | Department analysts | Data scientists, engineers |
- Mart types: **dependent** (fed from the warehouse), **independent** (fed directly from sources), **hybrid**.

## 3. Architecture
- **Layers**: sources → **staging** (raw landing, cleaning) → **warehouse** (integrated model) → **marts / presentation** → BI tools.
- **Inmon (top-down)**: build a normalised enterprise warehouse first, then marts.
- **Kimball (bottom-up)**: build dimensional marts with **conformed dimensions** that together form the warehouse.
- Cloud warehouses: Snowflake, BigQuery, Redshift, Azure Synapse, IBM Db2 Warehouse.

## 4. Dimensional modelling
- **Fact table**: numeric, additive **measures** of a business process (sales amount, waste collected) + foreign keys to dimensions.
- **Dimension table**: descriptive context (date, product, store, customer) used to filter and group.
- **Grain**: what one fact row represents — decide this **first** (e.g. one row per trip).
- Design steps (Kimball): choose the business process → declare the grain → identify dimensions → identify facts.
- Fact types: transaction, periodic snapshot, accumulating snapshot; measures can be additive, semi-additive (balances) or non-additive (ratios).
- **Surrogate keys** in dimensions (integers), independent of source system keys.

## 5. Star vs snowflake schema
| | Star | Snowflake |
|---|---|---|
| Dimensions | Denormalised (one table each) | Normalised into sub-tables |
| Joins | Fewer → faster queries | More joins |
| Storage | More redundancy | Less redundancy |
| Typical use | Most BI | Very large or shared hierarchies |

## 6. Slowly changing dimensions (SCD)
- **Type 1**: overwrite (no history).
- **Type 2**: new row with valid-from/valid-to dates and current flag (full history).
- **Type 3**: extra column for previous value (limited history).

## 7. Loading and verification
- Load **dimensions before facts** (foreign keys).
- Initial full load, then **incremental** loads. Verify row counts, totals, referential integrity, no unexpected NULLs.
- Data quality: validity, completeness, consistency, uniqueness.

## 8. OLAP queries
- **ROLLUP**: hierarchical subtotals (year → city → station → grand total); n+1 grouping levels.
- **CUBE**: subtotals for every combination of columns; 2ⁿ groupings.
- **GROUPING SETS**: only the groupings you list.
- **Materialized view / MQT** (Db2): pre-computed aggregate stored on disk; refresh when data changes.
- OLAP operations: **drill-down / roll-up**, **slice** (fix one dimension), **dice** (sub-cube on several), **pivot**.

## Course project
**Solid waste management company in Brazil**: design a star schema (`MyDimDate`, `MyDimWaste`, `MyDimZone`, `MyFactTrips`), then build the revised model (`DimDate`, `DimTruck`, `DimStation`, `FactTrips`), load it, and write GROUPING SETS / ROLLUP / CUBE queries plus a materialized view. (See `../project/`.)

## Interview questions
1. **Fact vs dimension?** Measures of an event vs descriptive context.
2. **What is grain and why decide it first?** Defines what a row means; all dimensions and facts must be true at that level.
3. **Star vs snowflake?** Denormalised fast queries vs normalised less redundancy.
4. **SCD Type 2 — how?** New row per change with effective dates and a current flag; surrogate key per version.
5. **ROLLUP vs CUBE?** Hierarchical subtotals vs all combinations.
6. **Inmon vs Kimball?** Top-down normalised EDW vs bottom-up dimensional marts with conformed dimensions.
