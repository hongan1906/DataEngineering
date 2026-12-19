# Supply chain analytics with dbt on Snowflake (TPC-H)

A **dbt** project on **Snowflake** that turns the TPC-H order data (~1.5M orders, ~6M order lines) into
supply chain KPIs a procurement or logistics team would actually use:

- **Supplier scorecard**: on-time delivery, lateness, returns, a 0–100 score and an A–D sourcing tier
- **OTIF** (on-time in-full) service level by month and order priority
- **Ship mode performance**: do urgent orders really travel faster?
- **Part supply risk**: thin stock cover and weak supplier base, per part
- **Supplier cost history**: SCD type 2 snapshot of unit costs and stock

It builds on my [COLEDEK23 Snowflake project](../COLEDEK23/tpch-snowflake-analytics/), which loads TPC-H
into a hand-written medallion pipeline (Streams, Tasks, stored procedures). This project models the same data
the dbt way: version-controlled SQL, tests, documentation and lineage.

> **Why supply chain?** I spent 5+ years in replenishment, S&OP and purchasing (Schneider Electric, KONE,
> Mitsubishi Logisnext). The KPIs here are the ones I used to calculate by hand in Excel and ERP reports.

---

## Lineage

```mermaid
flowchart LR
    subgraph src["Sources · SNOWFLAKE_SAMPLE_DATA.TPCH_SF1"]
        L[lineitem]; O[orders]; PS[partsupp]; P[part]; S[supplier]; C[customer]; N[nation]; R[region]
    end
    seed[(seed:<br/>ship_mode_categories)]

    subgraph stg["staging · views"]
        sL[stg_tpch__order_lines]; sO[stg_tpch__orders]; sPS[stg_tpch__part_suppliers]
        sP[stg_tpch__parts]; sS[stg_tpch__suppliers]; sC[stg_tpch__customers]
        sN[stg_tpch__nations]; sR[stg_tpch__regions]
    end

    subgraph int["intermediate · views"]
        iE[int_order_lines_enriched]; iG[int_geography]
    end

    subgraph core["marts / core · tables"]
        fL[fct_order_lines<br/>incremental]; fO[fct_orders]
        dS[dim_suppliers]; dP[dim_parts]; dC[dim_customers]
    end

    subgraph sc["marts / supply_chain · tables"]
        m1[mart_supplier_scorecard]; m2[mart_supplier_delivery_monthly]
        m3[mart_otif_monthly]; m4[mart_ship_mode_performance]; m5[mart_part_supply_risk]
    end

    L-->sL; O-->sO; PS-->sPS; P-->sP; S-->sS; C-->sC; N-->sN; R-->sR
    sL & sO & sPS & seed --> iE
    sN & sR --> iG
    iE --> fL --> fO
    sS & iG & sPS --> dS
    sP & sPS --> dP
    sC & iG --> dC
    fL & dS --> m1
    fL --> m2 & m4
    fO --> m3
    fL & dP & sPS & m1 --> m5
    sPS --> snap[(snapshot:<br/>snap_part_supplier_costs)]
```

## Models

| Layer | Model | Grain | What it is for |
|---|---|---|---|
| staging | `stg_tpch__*` (8) | 1 per source row | Rename cryptic TPC-H columns (`l_commitdate` → `commit_date`), light typing, surrogate keys |
| intermediate | `int_order_lines_enriched` | order line | Joins order header, supplier cost and ship mode; computes net amount, margin, lead times, delay days, on-time flag |
| intermediate | `int_geography` | nation | Nation + region in one place |
| core | `fct_order_lines` | order line | **Incremental** (MERGE on `order_line_id`, 3-day lookback), clustered by `ship_date` |
| core | `fct_orders` | order | Order roll-up: cycle time, OTIF flag |
| core | `dim_suppliers`, `dim_parts`, `dim_customers` | 1 per entity | Location, catalogue size, number of approved suppliers, supplier cost spread |
| supply_chain | `mart_supplier_scorecard` | supplier | Score = 50% on-time + 30% lateness + 20% returns (percentile ranks); tiers A–D |
| supply_chain | `mart_supplier_delivery_monthly` | supplier × month | Trend + 3-month rolling on-time rate |
| supply_chain | `mart_otif_monthly` | month × priority | OTIF rate vs line on-time rate, order cycle days |
| supply_chain | `mart_ship_mode_performance` | ship mode × priority | Order-to-ship, transit and lead time; on-time rate per mode |
| supply_chain | `mart_part_supply_risk` | part | Months of stock cover, weak-supplier share → low / medium / high risk |

### KPI definitions

| KPI | Definition |
|---|---|
| On-time delivery (line) | `receipt_date <= commit_date` |
| Delay days | `receipt_date − commit_date` (positive = late) |
| OTIF (order) | All lines of a fulfilled order on time. TPC-H has no short deliveries, so "in full" is approximated |
| Lead time | `order_date → receipt_date` in days |
| Net amount | `extended_price × (1 − discount)` – one macro (`net_amount`) used everywhere |
| Months of coverage | stock across all approved suppliers ÷ average monthly demand over the last 12 months of data |

## dbt features used

- **Sources** with a configurable location (`vars`), so the same models run on Snowflake's sample data or on the
  Bronze layer of my COLEDEK23 pipeline
- **Layered modelling**: staging → intermediate → marts, schemas `DBT_STAGING`, `DBT_INTERMEDIATE`, `DBT_MARTS`
- **Incremental model** with `merge`, a lookback window and `on_schema_change`; Snowflake **clustering key**
- **Snapshot** (SCD type 2, `check` strategy) on supplier unit cost and stock
- **Seed** for business reference data (ship mode → transport category)
- **Macros**: `net_amount`, `safe_ratio`, and a custom generic test `is_valid_rate`
- **Tests** (118 data tests + 1 unit test):
  - generic: `unique`, `not_null`, `relationships`, `accepted_values`
  - `dbt_utils`: `unique_combination_of_columns`, `accepted_range`, `expression_is_true`
  - singular: fact table reconciles to the source (line count and net amount), OTIF never above line on-time rate
  - **unit test** (dbt ≥ 1.8) on the on-time / delay / margin logic with hand-made input rows
- **Docs**: column descriptions, `{% docs %}` blocks for KPI definitions, `persist_docs` to Snowflake comments
- **CI**: GitHub Actions runs `dbt deps` + `dbt parse --warn-error` on every push

## Run it

Requires dbt Core ≥ 1.10 with `dbt-snowflake`, and the Snowflake objects from COLEDEK23
(`TPCH_WH`, `TPCH_ANALYTICS_DB`, role `TPCH_ADMIN`). Any Snowflake account can read the sample data.

```bash
pip install dbt-snowflake
cp profiles.yml.example ~/.dbt/profiles.yml     # then set SNOWFLAKE_ACCOUNT / SNOWFLAKE_USER
export SNOWFLAKE_ACCOUNT=... SNOWFLAKE_USER=...

dbt deps                 # installs dbt_utils
dbt debug                # checks the connection
dbt build                # seeds, models, snapshot and all tests, in dependency order
dbt docs generate && dbt docs serve    # browsable docs + lineage graph
```

Useful commands:

```bash
dbt build -s +mart_supplier_scorecard          # one mart and everything upstream
dbt build -s tag:supply_chain                  # only the supply chain marts
dbt build --vars '{tpch_database: TPCH_ANALYTICS_DB, tpch_schema: STAGING}'   # read COLEDEK23 Bronze
dbt test -s test_type:unit                      # unit tests only
dbt build -s fct_order_lines --full-refresh     # rebuild the incremental table from scratch
```

## Validation

Before publishing, I ran the full `dbt build` (20 models, seed, snapshot, 118 data tests, unit test) on a
scaled-down synthetic TPC-H dataset in DuckDB, then ran the incremental model a second time to check the MERGE.
All tests passed.

## Caveats

- TPC-H is a **synthetic benchmark**: delivery dates and returns are random, so differences between suppliers
  are statistical noise, and the on-time rate sits around 40% for everyone. The scorecard ranks suppliers
  **relative to each other** for that reason. The logic is what matters; on real ERP data the same models give
  real answers.
- Every TPC-H part has exactly 4 suppliers, so `is_single_source` is always false here. It is kept for real data.
- The data covers 1992–1998, so "last 12 months" is measured back from the newest order in the data.

## Next steps

- Orchestrate `dbt build` with Airflow (from my *Spark, dbt and Airflow* course) or Snowflake Tasks
- Source freshness checks once the Bronze layer is fed by Snowpipe
- A Power BI supplier scorecard on top of `mart_supplier_scorecard`

---
*An Truong · YADA – Yet An-other Data Anthusiast*
