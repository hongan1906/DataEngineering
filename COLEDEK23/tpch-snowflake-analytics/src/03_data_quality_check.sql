/* =============================================================================
   TPC-H ANALYTICS PROJECT
   PART 3 – Data exploration, data quality checks, performance optimization
   -----------------------------------------------------------------------------
   Prerequisite: Part 1 + Part 2 have run (Silver & Gold are populated).
   Exploration runs as TPCH_ANALYST (Silver/Gold); raw-layer checks need
   TPCH_DEVELOPER, which is the role used for the whole file.
   ============================================================================= */

USE ROLE TPCH_DEVELOPER;
USE WAREHOUSE TPCH_WH;
USE DATABASE TPCH_ANALYTICS_DB;


/* =============================================================================
   3.1 DATA PROFILING
   ============================================================================= */

-- 1. Row count per table, per layer
SELECT TABLE_SCHEMA,
       CASE TABLE_SCHEMA WHEN 'STAGING' THEN 'BRONZE' WHEN 'ANALYTICS' THEN 'SILVER'
                         WHEN 'REPORTS' THEN 'GOLD' END AS LAYER,
       TABLE_NAME, ROW_COUNT, ROUND(BYTES / 1024 / 1024, 1) AS SIZE_MB
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('STAGING', 'ANALYTICS', 'REPORTS')
  AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, ROW_COUNT DESC;

-- 2. Customers by country (with region and share of total)
SELECT C_REGION_NAME                                         AS REGION,
       C_NATION_NAME                                         AS COUNTRY,
       COUNT(DISTINCT C_CUSTKEY)                             AS CUSTOMER_COUNT,
       ROUND(100 * RATIO_TO_REPORT(COUNT(DISTINCT C_CUSTKEY)) OVER (), 2) AS PCT_OF_CUSTOMERS,
       ROUND(AVG(C_ACCTBAL), 2)                              AS AVG_ACCOUNT_BALANCE
FROM ANALYTICS.CUSTOMER_SILVER
GROUP BY C_REGION_NAME, C_NATION_NAME
ORDER BY CUSTOMER_COUNT DESC;

-- Same question on the raw layer (as in the assignment example)
SELECT N.N_NAME AS COUNTRY, COUNT(DISTINCT C.C_CUSTKEY) AS CUSTOMER_COUNT
FROM STAGING.CUSTOMER C
JOIN STAGING.NATION N ON C.C_NATIONKEY = N.N_NATIONKEY
GROUP BY N.N_NAME
ORDER BY CUSTOMER_COUNT DESC;

-- Revenue by region and country (international sales view)
SELECT c.C_REGION_NAME AS REGION, c.C_NATION_NAME AS COUNTRY,
       COUNT(DISTINCT o.O_ORDERKEY)        AS ORDERS,
       ROUND(SUM(o.O_TOTALPRICE) / 1e6, 2) AS REVENUE_MILLION
FROM ANALYTICS.ORDERS_SILVER o
JOIN ANALYTICS.CUSTOMER_SILVER c ON o.O_CUSTKEY = c.C_CUSTKEY
GROUP BY 1, 2
ORDER BY REVENUE_MILLION DESC;

-- 3. Orders by status
SELECT O_ORDERSTATUS, O_ORDERSTATUS_DESC,
       COUNT(*)                                          AS ORDER_COUNT,
       ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (), 2) AS PCT,
       ROUND(SUM(O_TOTALPRICE) / 1e6, 2)                 AS REVENUE_MILLION,
       ROUND(AVG(O_TOTALPRICE), 2)                       AS AVG_ORDER_VALUE
FROM ANALYTICS.ORDERS_SILVER
GROUP BY O_ORDERSTATUS, O_ORDERSTATUS_DESC
ORDER BY ORDER_COUNT DESC;

-- Orders by priority
SELECT O_PRIORITY_RANK, O_ORDERPRIORITY, COUNT(*) AS ORDER_COUNT
FROM ANALYTICS.ORDERS_SILVER
GROUP BY 1, 2
ORDER BY 1;

-- 4. Top 10 best-selling products (by quantity, with revenue)
SELECT L_PARTKEY,
       L_PART_NAME,
       L_PART_TYPE,
       SUM(L_QUANTITY)                     AS TOTAL_QUANTITY,
       COUNT(DISTINCT L_ORDERKEY)          AS ORDERS,
       ROUND(SUM(L_NET_PRICE), 2)          AS NET_REVENUE
FROM ANALYTICS.LINEITEM_SILVER
GROUP BY L_PARTKEY, L_PART_NAME, L_PART_TYPE
ORDER BY TOTAL_QUANTITY DESC
LIMIT 10;

-- Extra: shipping performance by ship mode (late = received after commit date)
SELECT L_SHIPMODE,
       COUNT(*)                                                  AS LINES,
       ROUND(100 * AVG(IFF(L_SHIP_DELAY_DAYS > 0, 1, 0)), 2)     AS PCT_LATE,
       ROUND(AVG(L_SHIP_DELAY_DAYS), 2)                          AS AVG_DELAY_DAYS
FROM ANALYTICS.LINEITEM_SILVER
GROUP BY L_SHIPMODE
ORDER BY PCT_LATE DESC;

-- Extra: customer tiers (Gold layer)
SELECT CUSTOMER_TIER, COUNT(*) AS CUSTOMERS, ROUND(SUM(TOTAL_SPENT) / 1e6, 2) AS SPENT_MILLION,
       SUM(IFF(TOTAL_ORDERS = 0, 1, 0)) AS CUSTOMERS_WITHOUT_ORDERS
FROM REPORTS.CUSTOMER_LTV
GROUP BY CUSTOMER_TIER
ORDER BY SPENT_MILLION DESC;


/* =============================================================================
   3.2 DATA QUALITY CHECKS
   One result set, one row per check: FAILED_ROWS = 0 means PASS.
   ============================================================================= */
WITH checks AS (
    -- ---------- NULL checks on keys / mandatory columns (Bronze) ----------
    SELECT 'NULL'          AS CHECK_TYPE, 'STAGING.ORDERS'   AS TABLE_NAME, 'O_ORDERKEY / O_CUSTKEY / O_ORDERDATE is NULL' AS CHECK_NAME,
           (SELECT COUNT(*) FROM STAGING.ORDERS WHERE O_ORDERKEY IS NULL OR O_CUSTKEY IS NULL OR O_ORDERDATE IS NULL) AS FAILED_ROWS
    UNION ALL
    SELECT 'NULL', 'STAGING.CUSTOMER', 'C_CUSTKEY / C_NATIONKEY is NULL',
           (SELECT COUNT(*) FROM STAGING.CUSTOMER WHERE C_CUSTKEY IS NULL OR C_NATIONKEY IS NULL)
    UNION ALL
    SELECT 'NULL', 'STAGING.LINEITEM', 'L_ORDERKEY / L_LINENUMBER / L_PARTKEY / L_SUPPKEY is NULL',
           (SELECT COUNT(*) FROM STAGING.LINEITEM WHERE L_ORDERKEY IS NULL OR L_LINENUMBER IS NULL OR L_PARTKEY IS NULL OR L_SUPPKEY IS NULL)
    UNION ALL
    SELECT 'NULL', 'ANALYTICS.CUSTOMER_SILVER', 'Nation / region not resolved by join',
           (SELECT COUNT(*) FROM ANALYTICS.CUSTOMER_SILVER WHERE C_NATION_NAME IS NULL OR C_REGION_NAME IS NULL)
    UNION ALL
    SELECT 'NULL', 'ANALYTICS.LINEITEM_SILVER', 'Part / supplier name not resolved by join',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER WHERE L_PART_NAME IS NULL OR L_SUPPLIER_NAME IS NULL)

    -- ---------- Duplicate checks ----------
    UNION ALL
    SELECT 'DUPLICATE', 'STAGING.ORDERS', 'Duplicate O_ORDERKEY in Bronze (expected > 0 after test batch)',
           (SELECT COUNT(*) FROM (SELECT O_ORDERKEY FROM STAGING.ORDERS GROUP BY 1 HAVING COUNT(*) > 1))
    UNION ALL
    SELECT 'DUPLICATE', 'ANALYTICS.ORDERS_SILVER', 'Duplicate O_ORDERKEY in Silver',
           (SELECT COUNT(*) FROM (SELECT O_ORDERKEY FROM ANALYTICS.ORDERS_SILVER GROUP BY 1 HAVING COUNT(*) > 1))
    UNION ALL
    SELECT 'DUPLICATE', 'ANALYTICS.CUSTOMER_SILVER', 'Duplicate C_CUSTKEY in Silver',
           (SELECT COUNT(*) FROM (SELECT C_CUSTKEY FROM ANALYTICS.CUSTOMER_SILVER GROUP BY 1 HAVING COUNT(*) > 1))
    UNION ALL
    SELECT 'DUPLICATE', 'ANALYTICS.LINEITEM_SILVER', 'Duplicate (L_ORDERKEY, L_LINENUMBER) in Silver',
           (SELECT COUNT(*) FROM (SELECT L_ORDERKEY, L_LINENUMBER FROM ANALYTICS.LINEITEM_SILVER GROUP BY 1, 2 HAVING COUNT(*) > 1))

    -- ---------- Referential integrity ----------
    UNION ALL
    SELECT 'REFERENTIAL', 'ANALYTICS.ORDERS_SILVER', 'Order customer not found in CUSTOMER_SILVER',
           (SELECT COUNT(*) FROM ANALYTICS.ORDERS_SILVER o
             WHERE NOT EXISTS (SELECT 1 FROM ANALYTICS.CUSTOMER_SILVER c WHERE c.C_CUSTKEY = o.O_CUSTKEY))
    UNION ALL
    SELECT 'REFERENTIAL', 'ANALYTICS.LINEITEM_SILVER', 'Line item without an order',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER l
             WHERE NOT EXISTS (SELECT 1 FROM ANALYTICS.ORDERS_SILVER o WHERE o.O_ORDERKEY = l.L_ORDERKEY))
    UNION ALL
    SELECT 'REFERENTIAL', 'ANALYTICS.LINEITEM_SILVER', '(part, supplier) pair not in PARTSUPP',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER l
             WHERE NOT EXISTS (SELECT 1 FROM STAGING.PARTSUPP ps
                               WHERE ps.PS_PARTKEY = l.L_PARTKEY AND ps.PS_SUPPKEY = l.L_SUPPKEY))

    -- ---------- Business rules / valid ranges ----------
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.ORDERS_SILVER', 'O_TOTALPRICE <= 0',
           (SELECT COUNT(*) FROM ANALYTICS.ORDERS_SILVER WHERE O_TOTALPRICE <= 0)
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.ORDERS_SILVER', 'Unknown order status',
           (SELECT COUNT(*) FROM ANALYTICS.ORDERS_SILVER WHERE O_ORDERSTATUS_DESC = 'UNKNOWN')
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.LINEITEM_SILVER', 'L_DISCOUNT outside 0–0.10 or L_TAX outside 0–0.08',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER
             WHERE L_DISCOUNT NOT BETWEEN 0 AND 0.10 OR L_TAX NOT BETWEEN 0 AND 0.08)
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.LINEITEM_SILVER', 'L_QUANTITY <= 0',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER WHERE L_QUANTITY <= 0)
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.LINEITEM_SILVER', 'Receipt date before ship date',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER WHERE L_RECEIPTDATE < L_SHIPDATE)
    UNION ALL
    SELECT 'RULE', 'ANALYTICS.LINEITEM_SILVER', 'Net price calculation mismatch',
           (SELECT COUNT(*) FROM ANALYTICS.LINEITEM_SILVER
             WHERE ABS(L_NET_PRICE - L_EXTENDEDPRICE * (1 - L_DISCOUNT)) > 0.01)

    -- ---------- Reconciliation Bronze vs Silver ----------
    UNION ALL
    SELECT 'RECONCILIATION', 'ORDERS', 'Distinct keys Bronze - rows Silver',
           ABS((SELECT COUNT(DISTINCT O_ORDERKEY) FROM STAGING.ORDERS) - (SELECT COUNT(*) FROM ANALYTICS.ORDERS_SILVER))
    UNION ALL
    SELECT 'RECONCILIATION', 'CUSTOMER', 'Distinct keys Bronze - rows Silver',
           ABS((SELECT COUNT(DISTINCT C_CUSTKEY) FROM STAGING.CUSTOMER) - (SELECT COUNT(*) FROM ANALYTICS.CUSTOMER_SILVER))
    UNION ALL
    SELECT 'RECONCILIATION', 'REVENUE', 'SUM(O_TOTALPRICE) Silver vs DAILY_SALES_SUMMARY (cents)',
           ABS(ROUND(((SELECT SUM(O_TOTALPRICE) FROM ANALYTICS.ORDERS_SILVER)
                    - (SELECT SUM(TOTAL_REVENUE) FROM REPORTS.DAILY_SALES_SUMMARY)) * 100))
)
SELECT CHECK_TYPE, TABLE_NAME, CHECK_NAME, FAILED_ROWS,
       IFF(FAILED_ROWS = 0, '✅ PASS', '❌ FAIL') AS RESULT
FROM checks
ORDER BY CHECK_TYPE, TABLE_NAME;
-- Notes:
--  * Bronze ORDERS has a duplicate key on purpose after the test batch (Part 2)
--    -> Silver has none: this is exactly what the Silver layer is for.
--  * C_ACCTBAL < 0 is VALID in TPC-H (customers in debt), so it is not a failed rule.

-- Column-level NULL profile for the CUSTOMER Bronze table (all columns in one pass)
SELECT COUNT(*)                         AS TOTAL_ROWS,
       COUNT(*) - COUNT(C_NAME)         AS NULL_NAME,
       COUNT(*) - COUNT(C_ADDRESS)      AS NULL_ADDRESS,
       COUNT(*) - COUNT(C_PHONE)        AS NULL_PHONE,
       COUNT(*) - COUNT(C_ACCTBAL)      AS NULL_ACCTBAL,
       COUNT(*) - COUNT(C_MKTSEGMENT)   AS NULL_MKTSEGMENT,
       COUNT(*) - COUNT(C_COMMENT)      AS NULL_COMMENT
FROM STAGING.CUSTOMER;

-- Show the duplicate rows in Bronze and how Silver resolved them
SELECT 'BRONZE' AS LAYER, O_ORDERKEY, O_CUSTKEY, O_COMMENT, _SOURCE_FILE AS SOURCE
FROM STAGING.ORDERS
WHERE O_ORDERKEY IN (SELECT O_ORDERKEY FROM STAGING.ORDERS GROUP BY 1 HAVING COUNT(*) > 1)
UNION ALL
SELECT 'SILVER', O_ORDERKEY, O_CUSTKEY, O_COMMENT, SOURCE_FILE
FROM ANALYTICS.ORDERS_SILVER
WHERE O_ORDERKEY IN (SELECT O_ORDERKEY FROM STAGING.ORDERS GROUP BY 1 HAVING COUNT(*) > 1)
ORDER BY O_ORDERKEY, LAYER;


/* =============================================================================
   3.3 PERFORMANCE OPTIMIZATION WITH EXPLAIN, QUERY PROFILE, QUERY HISTORY
   ============================================================================= */

-- Turn off the result cache so timings are honest
ALTER SESSION SET USE_CACHED_RESULT = FALSE;
ALTER SESSION SET QUERY_TAG = 'TPCH_PERF_TEST';

-- ---------- Query A: "naive" version ----------------------------------------
-- Revenue per region for 1995, joining the raw tables with SELECT * in a subquery
-- and filtering AFTER the aggregation.
EXPLAIN USING TEXT
SELECT REGION, SUM(REVENUE) AS REVENUE
FROM (
    SELECT r.R_NAME AS REGION, YEAR(o.O_ORDERDATE) AS Y,
           l.L_EXTENDEDPRICE * (1 - l.L_DISCOUNT) AS REVENUE, l.*, o.*
    FROM STAGING.LINEITEM l
    JOIN STAGING.ORDERS   o ON l.L_ORDERKEY  = o.O_ORDERKEY
    JOIN STAGING.CUSTOMER c ON o.O_CUSTKEY   = c.C_CUSTKEY
    JOIN STAGING.NATION   n ON c.C_NATIONKEY = n.N_NATIONKEY
    JOIN STAGING.REGION   r ON n.N_REGIONKEY = r.R_REGIONKEY
)
WHERE Y = 1995
GROUP BY REGION;

-- Run it and keep its query id
SELECT REGION, SUM(REVENUE) AS REVENUE
FROM (
    SELECT r.R_NAME AS REGION, YEAR(o.O_ORDERDATE) AS Y,
           l.L_EXTENDEDPRICE * (1 - l.L_DISCOUNT) AS REVENUE, l.*, o.*
    FROM STAGING.LINEITEM l
    JOIN STAGING.ORDERS   o ON l.L_ORDERKEY  = o.O_ORDERKEY
    JOIN STAGING.CUSTOMER c ON o.O_CUSTKEY   = c.C_CUSTKEY
    JOIN STAGING.NATION   n ON c.C_NATIONKEY = n.N_NATIONKEY
    JOIN STAGING.REGION   r ON n.N_REGIONKEY = r.R_REGIONKEY
)
WHERE Y = 1995
GROUP BY REGION;
SET QID_NAIVE = LAST_QUERY_ID();

-- ---------- Query B: optimized version --------------------------------------
--  * uses the Silver layer (already enriched -> 2 joins instead of 4)
--  * only the needed columns (columnar storage reads less data)
--  * sargable date range on the raw column instead of YEAR(...) = 1995,
--    so micro-partition pruning on O_ORDERDATE can work
--  * re-uses the pre-computed L_NET_PRICE
EXPLAIN USING TABULAR
SELECT c.C_REGION_NAME AS REGION, SUM(l.L_NET_PRICE) AS REVENUE
FROM ANALYTICS.ORDERS_SILVER   o
JOIN ANALYTICS.LINEITEM_SILVER l ON l.L_ORDERKEY = o.O_ORDERKEY
JOIN ANALYTICS.CUSTOMER_SILVER c ON c.C_CUSTKEY  = o.O_CUSTKEY
WHERE o.O_ORDERDATE >= '1995-01-01' AND o.O_ORDERDATE < '1996-01-01'
GROUP BY c.C_REGION_NAME;

SELECT c.C_REGION_NAME AS REGION, SUM(l.L_NET_PRICE) AS REVENUE
FROM ANALYTICS.ORDERS_SILVER   o
JOIN ANALYTICS.LINEITEM_SILVER l ON l.L_ORDERKEY = o.O_ORDERKEY
JOIN ANALYTICS.CUSTOMER_SILVER c ON c.C_CUSTKEY  = o.O_CUSTKEY
WHERE o.O_ORDERDATE >= '1995-01-01' AND o.O_ORDERDATE < '1996-01-01'
GROUP BY c.C_REGION_NAME;
SET QID_OPTIMIZED = LAST_QUERY_ID();

-- ---------- Query C: the Gold layer answers the same business question -----
-- (daily KPIs are pre-aggregated -> tiny scan). Use this for dashboards.
SELECT ORDER_YEAR, SUM(TOTAL_REVENUE) AS REVENUE, SUM(TOTAL_ORDERS) AS ORDERS
FROM REPORTS.DAILY_SALES_SUMMARY
WHERE ORDER_YEAR = 1995
GROUP BY ORDER_YEAR;
SET QID_GOLD = LAST_QUERY_ID();

-- ---------- Query Profile in SQL (same data as the Snowsight "Query Profile" tab)
SELECT OPERATOR_ID, OPERATOR_TYPE,
       OPERATOR_STATISTICS:pruning:partitions_scanned::INT AS PARTITIONS_SCANNED,
       OPERATOR_STATISTICS:pruning:partitions_total::INT   AS PARTITIONS_TOTAL,
       OPERATOR_STATISTICS:output_rows::INT                AS OUTPUT_ROWS,
       EXECUTION_TIME_BREAKDOWN:overall_percentage::FLOAT  AS PCT_OF_TIME
FROM TABLE(GET_QUERY_OPERATOR_STATS($QID_NAIVE))
ORDER BY PCT_OF_TIME DESC NULLS LAST;

SELECT OPERATOR_ID, OPERATOR_TYPE,
       OPERATOR_STATISTICS:pruning:partitions_scanned::INT AS PARTITIONS_SCANNED,
       OPERATOR_STATISTICS:pruning:partitions_total::INT   AS PARTITIONS_TOTAL,
       OPERATOR_STATISTICS:output_rows::INT                AS OUTPUT_ROWS,
       EXECUTION_TIME_BREAKDOWN:overall_percentage::FLOAT  AS PCT_OF_TIME
FROM TABLE(GET_QUERY_OPERATOR_STATS($QID_OPTIMIZED))
ORDER BY PCT_OF_TIME DESC NULLS LAST;
-- In Snowsight: Monitoring » Query History » click the query id » "Query Profile"
-- Look at: Partitions scanned vs total, Bytes scanned, Bytes spilled, the most expensive node.

-- ---------- Query History: compare the three versions -----------------------
SELECT QUERY_ID,
       CASE QUERY_ID WHEN $QID_NAIVE THEN 'A - naive'
                     WHEN $QID_OPTIMIZED THEN 'B - optimized (Silver)'
                     WHEN $QID_GOLD THEN 'C - Gold aggregate' END AS VERSION,
       TOTAL_ELAPSED_TIME                         AS ELAPSED_MS,
       COMPILATION_TIME                           AS COMPILE_MS,
       EXECUTION_TIME                             AS EXECUTE_MS,
       ROUND(BYTES_SCANNED / 1024 / 1024, 1)      AS MB_SCANNED,
       ROWS_PRODUCED
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_SESSION(RESULT_LIMIT => 200))
WHERE QUERY_ID IN ($QID_NAIVE, $QID_OPTIMIZED, $QID_GOLD)
ORDER BY ELAPSED_MS DESC;

-- Slowest queries of the project in the last day
SELECT QUERY_ID, LEFT(QUERY_TEXT, 80) AS QUERY_START, ROLE_NAME, TOTAL_ELAPSED_TIME AS ELAPSED_MS,
       ROUND(BYTES_SCANNED / 1024 / 1024, 1) AS MB_SCANNED, EXECUTION_STATUS
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_WAREHOUSE(WAREHOUSE_NAME => 'TPCH_WH', RESULT_LIMIT => 1000))
WHERE START_TIME >= DATEADD('day', -1, CURRENT_TIMESTAMP())
ORDER BY TOTAL_ELAPSED_TIME DESC
LIMIT 10;

-- How well is ORDERS_SILVER clustered on order date? (informational – no
-- clustering key is needed at 1 GB; consider one only for multi-TB tables)
SELECT SYSTEM$CLUSTERING_INFORMATION('TPCH_ANALYTICS_DB.ANALYTICS.ORDERS_SILVER', '(O_ORDERDATE)');

ALTER SESSION UNSET QUERY_TAG;
ALTER SESSION SET USE_CACHED_RESULT = TRUE;


/* =============================================================================
   3.4 (OPTIONAL, Bài 4 – Security) Secure view for report consumers
   VIEWER only sees Gold. A SECURE view hides its definition and does not expose
   underlying data through optimizer tricks. Phone numbers are masked here.
   ============================================================================= */
CREATE OR REPLACE SECURE VIEW REPORTS.V_CUSTOMER_LTV_SECURE AS
SELECT ltv.C_CUSTKEY,
       ltv.C_NAME,
       ltv.C_NATION_NAME,
       ltv.C_REGION_NAME,
       ltv.C_MKTSEGMENT,
       ltv.TOTAL_ORDERS,
       ltv.TOTAL_SPENT,
       ltv.CUSTOMER_TIER,
       ltv.IS_ACTIVE,
       CASE WHEN IS_ROLE_IN_SESSION('TPCH_ANALYST') THEN cs.C_PHONE
            ELSE REGEXP_REPLACE(cs.C_PHONE, '[0-9]{4}$', 'XXXX') END AS C_PHONE
FROM REPORTS.CUSTOMER_LTV ltv
JOIN ANALYTICS.CUSTOMER_SILVER cs ON cs.C_CUSTKEY = ltv.C_CUSTKEY;

-- Test as VIEWER (gets SELECT through the future grant on REPORTS views)
USE ROLE TPCH_VIEWER;
SELECT * FROM TPCH_ANALYTICS_DB.REPORTS.V_CUSTOMER_LTV_SECURE LIMIT 5;    -- phone masked
USE ROLE TPCH_DEVELOPER;
SELECT * FROM TPCH_ANALYTICS_DB.REPORTS.V_CUSTOMER_LTV_SECURE LIMIT 5;    -- phone visible
