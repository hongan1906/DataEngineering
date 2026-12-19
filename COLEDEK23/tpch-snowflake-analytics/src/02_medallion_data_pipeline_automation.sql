/* =============================================================================
   TPC-H ANALYTICS PROJECT
   PART 2 – Medallion architecture (Bronze -> Silver -> Gold)
            with Streams (CDC), Stored Procedures, Tasks and Snowpipe
   -----------------------------------------------------------------------------
   Prerequisite: 01_database_stage_roles.sql has been run.

   Flow:
     files -> @TPCH_DATA_STAGE -> COPY INTO / Snowpipe -> BRONZE (STAGING)
           -> Streams capture new rows
           -> Task DAG calls stored procedures
           -> SILVER (ANALYTICS) -> GOLD (REPORTS)

   Task DAG (all tasks live in schema ANALYTICS):

     TASK_BRONZE_TO_SILVER_ORDERS   (root, every 5 min, only WHEN a stream has data)
        ├── TASK_BRONZE_TO_SILVER_CUSTOMERS
        ├── TASK_BRONZE_TO_SILVER_LINEITEM
        ├── TASK_SILVER_TO_GOLD_DAILY_SALES          (after ORDERS)
        └── TASK_SILVER_TO_GOLD_CUSTOMER_LTV         (after ORDERS + CUSTOMERS)
   ============================================================================= */

USE ROLE TPCH_DEVELOPER;
USE WAREHOUSE TPCH_WH;
USE DATABASE TPCH_ANALYTICS_DB;


/* -----------------------------------------------------------------------------
   2.1 BRONZE LAYER – already loaded in Part 1
   ----------------------------------------------------------------------------- */
SELECT 'ORDERS'   AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM STAGING.ORDERS
UNION ALL SELECT 'CUSTOMER', COUNT(*) FROM STAGING.CUSTOMER
UNION ALL SELECT 'LINEITEM', COUNT(*) FROM STAGING.LINEITEM;


/* -----------------------------------------------------------------------------
   2.2 SILVER LAYER (schema ANALYTICS)
   Note: Snowflake does NOT enforce PRIMARY KEY constraints (they are metadata
   only). Uniqueness is guaranteed by the MERGE + QUALIFY logic in the procedures.
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE TABLE ANALYTICS.ORDERS_SILVER (
    O_ORDERKEY         NUMBER(38,0) PRIMARY KEY,
    O_CUSTKEY          NUMBER(38,0),
    O_ORDERSTATUS      VARCHAR(1),
    O_ORDERSTATUS_DESC VARCHAR(20),        -- Enriched: F/O/P -> FULFILLED/OPEN/PARTIAL
    O_TOTALPRICE       NUMBER(12,2),
    O_ORDERDATE        DATE,
    O_ORDER_YEAR       NUMBER(4,0),        -- Derived
    O_ORDER_MONTH      NUMBER(2,0),        -- Derived
    O_ORDER_QUARTER    NUMBER(1,0),        -- Derived
    O_ORDERPRIORITY    VARCHAR(15),
    O_PRIORITY_RANK    NUMBER(1,0),        -- Derived: '1-URGENT' -> 1 ... '5-LOW' -> 5
    O_CLERK            VARCHAR(15),
    O_CLERK_ID         NUMBER(9,0),        -- Derived: 'Clerk#000000951' -> 951
    O_SHIPPRIORITY     NUMBER(38,0),
    O_COMMENT          VARCHAR(79),
    -- Metadata columns
    SOURCE_FILE        VARCHAR(256),
    FIRST_LOADED_AT    TIMESTAMP_NTZ,
    LAST_UPDATED_AT    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE ANALYTICS.CUSTOMER_SILVER (
    C_CUSTKEY      NUMBER(38,0) PRIMARY KEY,
    C_NAME         VARCHAR(25),
    C_ADDRESS      VARCHAR(40),
    C_NATIONKEY    NUMBER(38,0),
    C_NATION_NAME  VARCHAR(25),            -- Joined from NATION
    C_REGIONKEY    NUMBER(38,0),           -- Joined from NATION -> REGION
    C_REGION_NAME  VARCHAR(25),            -- Joined from REGION
    C_PHONE        VARCHAR(15),
    C_ACCTBAL      NUMBER(12,2),
    C_MKTSEGMENT   VARCHAR(10),
    C_COMMENT      VARCHAR(117),
    LOAD_TIMESTAMP TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE ANALYTICS.LINEITEM_SILVER (
    L_ORDERKEY        NUMBER(38,0),
    L_LINENUMBER      NUMBER(38,0),
    L_PARTKEY         NUMBER(38,0),
    L_PART_NAME       VARCHAR(55),         -- Joined from PART
    L_PART_TYPE       VARCHAR(25),         -- Joined from PART
    L_SUPPKEY         NUMBER(38,0),
    L_SUPPLIER_NAME   VARCHAR(25),         -- Joined from SUPPLIER
    L_QUANTITY        NUMBER(12,2),
    L_EXTENDEDPRICE   NUMBER(12,2),
    L_DISCOUNT        NUMBER(12,2),
    L_TAX             NUMBER(12,2),
    L_RETURNFLAG      VARCHAR(1),
    L_LINESTATUS      VARCHAR(1),
    L_SHIPDATE        DATE,
    L_COMMITDATE      DATE,
    L_RECEIPTDATE     DATE,
    L_SHIPINSTRUCT    VARCHAR(25),
    L_SHIPMODE        VARCHAR(10),
    L_COMMENT         VARCHAR(44),
    -- Calculated columns
    L_NET_PRICE       NUMBER(12,2),        -- EXTENDEDPRICE * (1 - DISCOUNT)
    L_FINAL_PRICE     NUMBER(12,2),        -- NET_PRICE * (1 + TAX)
    L_SHIP_DELAY_DAYS NUMBER(38,0),        -- RECEIPTDATE - COMMITDATE (positive = late)
    LOAD_TIMESTAMP    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    PRIMARY KEY (L_ORDERKEY, L_LINENUMBER)
);


/* -----------------------------------------------------------------------------
   2.3 GOLD LAYER (schema REPORTS)
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE TABLE REPORTS.DAILY_SALES_SUMMARY (
    SUMMARY_DATE    DATE PRIMARY KEY,
    ORDER_YEAR      NUMBER(4,0),
    ORDER_MONTH     NUMBER(2,0),
    ORDER_QUARTER   NUMBER(1,0),
    TOTAL_ORDERS    NUMBER(38,0),
    TOTAL_CUSTOMERS NUMBER(38,0),
    TOTAL_REVENUE   NUMBER(15,2),
    AVG_ORDER_VALUE NUMBER(15,2),
    MIN_ORDER_VALUE NUMBER(15,2),
    MAX_ORDER_VALUE NUMBER(15,2),
    LOAD_TIMESTAMP  TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE REPORTS.CUSTOMER_LTV (
    C_CUSTKEY            NUMBER(38,0) PRIMARY KEY,
    C_NAME               VARCHAR(25),
    C_NATION_NAME        VARCHAR(25),
    C_REGION_NAME        VARCHAR(25),
    C_MKTSEGMENT         VARCHAR(10),
    TOTAL_ORDERS         NUMBER(38,0),
    TOTAL_SPENT          NUMBER(15,2),
    AVG_ORDER_VALUE      NUMBER(15,2),
    FIRST_ORDER_DATE     DATE,
    LAST_ORDER_DATE      DATE,
    CUSTOMER_TENURE_DAYS NUMBER(38,0),
    CUSTOMER_TIER        VARCHAR(20),      -- VIP, GOLD, SILVER, BRONZE, STANDARD
    IS_ACTIVE            BOOLEAN,          -- Has an order in the last 90 days
    LOAD_TIMESTAMP       TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);


/* -----------------------------------------------------------------------------
   STREAMS (CDC on Bronze)
   APPEND_ONLY     : Bronze is only ever appended to by COPY INTO / Snowpipe.
   SHOW_INITIAL_ROWS: the first time each stream is consumed it also returns the
                     rows that are already in the table -> the very same
                     procedures do the initial full load AND later incremental loads.
   !! If you re-run Part 1 (CREATE OR REPLACE TABLE), re-create these streams.
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE STREAM STAGING.STR_ORDERS_BRONZE
    ON TABLE STAGING.ORDERS   APPEND_ONLY = TRUE SHOW_INITIAL_ROWS = TRUE
    COMMENT = 'CDC on Bronze ORDERS';
CREATE OR REPLACE STREAM STAGING.STR_CUSTOMER_BRONZE
    ON TABLE STAGING.CUSTOMER APPEND_ONLY = TRUE SHOW_INITIAL_ROWS = TRUE
    COMMENT = 'CDC on Bronze CUSTOMER';
CREATE OR REPLACE STREAM STAGING.STR_LINEITEM_BRONZE
    ON TABLE STAGING.LINEITEM APPEND_ONLY = TRUE SHOW_INITIAL_ROWS = TRUE
    COMMENT = 'CDC on Bronze LINEITEM';

SHOW STREAMS IN SCHEMA STAGING;


/* -----------------------------------------------------------------------------
   2.4 STORED PROCEDURES (transformation logic)
   Bronze -> Silver : MERGE (upsert) from the stream, deduplicated with QUALIFY.
                      Reading a stream inside a committed DML advances its offset
                      (= the stream is "consumed").
   Silver -> Gold   : INSERT OVERWRITE (atomic full rebuild of the aggregates;
                      cheap at this size and always consistent).
   ----------------------------------------------------------------------------- */

-- ---------- Bronze -> Silver : ORDERS -----------------------------------------
CREATE OR REPLACE PROCEDURE ANALYTICS.SP_BRONZE_TO_SILVER_ORDERS()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    rows_affected INTEGER DEFAULT 0;
BEGIN
    MERGE INTO TPCH_ANALYTICS_DB.ANALYTICS.ORDERS_SILVER AS tgt
    USING (
        SELECT
            O_ORDERKEY,
            O_CUSTKEY,
            UPPER(TRIM(O_ORDERSTATUS))                                  AS O_ORDERSTATUS,
            CASE UPPER(TRIM(O_ORDERSTATUS))
                 WHEN 'F' THEN 'FULFILLED'
                 WHEN 'O' THEN 'OPEN'
                 WHEN 'P' THEN 'PARTIAL'
                 ELSE 'UNKNOWN' END                                     AS O_ORDERSTATUS_DESC,
            O_TOTALPRICE,
            O_ORDERDATE,
            YEAR(O_ORDERDATE)                                           AS O_ORDER_YEAR,
            MONTH(O_ORDERDATE)                                          AS O_ORDER_MONTH,
            QUARTER(O_ORDERDATE)                                        AS O_ORDER_QUARTER,
            UPPER(TRIM(O_ORDERPRIORITY))                                AS O_ORDERPRIORITY,
            TRY_TO_NUMBER(LEFT(TRIM(O_ORDERPRIORITY), 1))               AS O_PRIORITY_RANK,
            TRIM(O_CLERK)                                               AS O_CLERK,
            TRY_TO_NUMBER(SPLIT_PART(O_CLERK, '#', 2))                  AS O_CLERK_ID,
            O_SHIPPRIORITY,
            TRIM(O_COMMENT)                                             AS O_COMMENT,
            _SOURCE_FILE                                                AS SOURCE_FILE,
            _LOADED_AT                                                  AS LOADED_AT
        FROM TPCH_ANALYTICS_DB.STAGING.STR_ORDERS_BRONZE
        WHERE O_ORDERKEY IS NOT NULL                -- basic data-quality gate
          AND O_ORDERDATE IS NOT NULL
        QUALIFY ROW_NUMBER() OVER (PARTITION BY O_ORDERKEY
                                   ORDER BY _LOADED_AT DESC, _SOURCE_FILE DESC) = 1   -- dedup: latest wins
    ) AS src
    ON tgt.O_ORDERKEY = src.O_ORDERKEY
    WHEN MATCHED THEN UPDATE SET
        tgt.O_CUSTKEY          = src.O_CUSTKEY,
        tgt.O_ORDERSTATUS      = src.O_ORDERSTATUS,
        tgt.O_ORDERSTATUS_DESC = src.O_ORDERSTATUS_DESC,
        tgt.O_TOTALPRICE       = src.O_TOTALPRICE,
        tgt.O_ORDERDATE        = src.O_ORDERDATE,
        tgt.O_ORDER_YEAR       = src.O_ORDER_YEAR,
        tgt.O_ORDER_MONTH      = src.O_ORDER_MONTH,
        tgt.O_ORDER_QUARTER    = src.O_ORDER_QUARTER,
        tgt.O_ORDERPRIORITY    = src.O_ORDERPRIORITY,
        tgt.O_PRIORITY_RANK    = src.O_PRIORITY_RANK,
        tgt.O_CLERK            = src.O_CLERK,
        tgt.O_CLERK_ID         = src.O_CLERK_ID,
        tgt.O_SHIPPRIORITY     = src.O_SHIPPRIORITY,
        tgt.O_COMMENT          = src.O_COMMENT,
        tgt.SOURCE_FILE        = src.SOURCE_FILE,
        tgt.LAST_UPDATED_AT    = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT (
        O_ORDERKEY, O_CUSTKEY, O_ORDERSTATUS, O_ORDERSTATUS_DESC, O_TOTALPRICE, O_ORDERDATE,
        O_ORDER_YEAR, O_ORDER_MONTH, O_ORDER_QUARTER, O_ORDERPRIORITY, O_PRIORITY_RANK,
        O_CLERK, O_CLERK_ID, O_SHIPPRIORITY, O_COMMENT, SOURCE_FILE, FIRST_LOADED_AT, LAST_UPDATED_AT)
    VALUES (
        src.O_ORDERKEY, src.O_CUSTKEY, src.O_ORDERSTATUS, src.O_ORDERSTATUS_DESC, src.O_TOTALPRICE, src.O_ORDERDATE,
        src.O_ORDER_YEAR, src.O_ORDER_MONTH, src.O_ORDER_QUARTER, src.O_ORDERPRIORITY, src.O_PRIORITY_RANK,
        src.O_CLERK, src.O_CLERK_ID, src.O_SHIPPRIORITY, src.O_COMMENT, src.SOURCE_FILE, src.LOADED_AT, CURRENT_TIMESTAMP());

    rows_affected := SQLROWCOUNT;
    RETURN 'ORDERS_SILVER rows inserted/updated: ' || rows_affected;
END;
$$;

-- ---------- Bronze -> Silver : CUSTOMER (enriched with NATION + REGION) -------
CREATE OR REPLACE PROCEDURE ANALYTICS.SP_BRONZE_TO_SILVER_CUSTOMERS()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    rows_affected INTEGER DEFAULT 0;
BEGIN
    MERGE INTO TPCH_ANALYTICS_DB.ANALYTICS.CUSTOMER_SILVER AS tgt
    USING (
        SELECT
            c.C_CUSTKEY,
            TRIM(c.C_NAME)               AS C_NAME,
            TRIM(c.C_ADDRESS)            AS C_ADDRESS,
            c.C_NATIONKEY,
            n.N_NAME                     AS C_NATION_NAME,
            n.N_REGIONKEY                AS C_REGIONKEY,
            r.R_NAME                     AS C_REGION_NAME,
            TRIM(c.C_PHONE)              AS C_PHONE,
            c.C_ACCTBAL,
            UPPER(TRIM(c.C_MKTSEGMENT))  AS C_MKTSEGMENT,
            TRIM(c.C_COMMENT)            AS C_COMMENT
        FROM TPCH_ANALYTICS_DB.STAGING.STR_CUSTOMER_BRONZE c
        LEFT JOIN TPCH_ANALYTICS_DB.STAGING.NATION n ON c.C_NATIONKEY = n.N_NATIONKEY
        LEFT JOIN TPCH_ANALYTICS_DB.STAGING.REGION r ON n.N_REGIONKEY = r.R_REGIONKEY
        WHERE c.C_CUSTKEY IS NOT NULL
        QUALIFY ROW_NUMBER() OVER (PARTITION BY c.C_CUSTKEY
                                   ORDER BY c._LOADED_AT DESC, c._SOURCE_FILE DESC) = 1
    ) AS src
    ON tgt.C_CUSTKEY = src.C_CUSTKEY
    WHEN MATCHED THEN UPDATE SET
        tgt.C_NAME         = src.C_NAME,
        tgt.C_ADDRESS      = src.C_ADDRESS,
        tgt.C_NATIONKEY    = src.C_NATIONKEY,
        tgt.C_NATION_NAME  = src.C_NATION_NAME,
        tgt.C_REGIONKEY    = src.C_REGIONKEY,
        tgt.C_REGION_NAME  = src.C_REGION_NAME,
        tgt.C_PHONE        = src.C_PHONE,
        tgt.C_ACCTBAL      = src.C_ACCTBAL,
        tgt.C_MKTSEGMENT   = src.C_MKTSEGMENT,
        tgt.C_COMMENT      = src.C_COMMENT,
        tgt.LOAD_TIMESTAMP = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT (
        C_CUSTKEY, C_NAME, C_ADDRESS, C_NATIONKEY, C_NATION_NAME, C_REGIONKEY, C_REGION_NAME,
        C_PHONE, C_ACCTBAL, C_MKTSEGMENT, C_COMMENT, LOAD_TIMESTAMP)
    VALUES (
        src.C_CUSTKEY, src.C_NAME, src.C_ADDRESS, src.C_NATIONKEY, src.C_NATION_NAME, src.C_REGIONKEY, src.C_REGION_NAME,
        src.C_PHONE, src.C_ACCTBAL, src.C_MKTSEGMENT, src.C_COMMENT, CURRENT_TIMESTAMP());

    rows_affected := SQLROWCOUNT;
    RETURN 'CUSTOMER_SILVER rows inserted/updated: ' || rows_affected;
END;
$$;

-- ---------- Bronze -> Silver : LINEITEM (enriched with PART + SUPPLIER) -------
CREATE OR REPLACE PROCEDURE ANALYTICS.SP_BRONZE_TO_SILVER_LINEITEM()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    rows_affected INTEGER DEFAULT 0;
BEGIN
    MERGE INTO TPCH_ANALYTICS_DB.ANALYTICS.LINEITEM_SILVER AS tgt
    USING (
        SELECT
            l.L_ORDERKEY,
            l.L_LINENUMBER,
            l.L_PARTKEY,
            p.P_NAME                                                     AS L_PART_NAME,
            p.P_TYPE                                                     AS L_PART_TYPE,
            l.L_SUPPKEY,
            s.S_NAME                                                     AS L_SUPPLIER_NAME,
            l.L_QUANTITY,
            l.L_EXTENDEDPRICE,
            l.L_DISCOUNT,
            l.L_TAX,
            UPPER(TRIM(l.L_RETURNFLAG))                                  AS L_RETURNFLAG,
            UPPER(TRIM(l.L_LINESTATUS))                                  AS L_LINESTATUS,
            l.L_SHIPDATE,
            l.L_COMMITDATE,
            l.L_RECEIPTDATE,
            TRIM(l.L_SHIPINSTRUCT)                                       AS L_SHIPINSTRUCT,
            TRIM(l.L_SHIPMODE)                                           AS L_SHIPMODE,
            TRIM(l.L_COMMENT)                                            AS L_COMMENT,
            ROUND(l.L_EXTENDEDPRICE * (1 - l.L_DISCOUNT), 2)                     AS L_NET_PRICE,
            ROUND(l.L_EXTENDEDPRICE * (1 - l.L_DISCOUNT) * (1 + l.L_TAX), 2)     AS L_FINAL_PRICE,
            DATEDIFF('day', l.L_COMMITDATE, l.L_RECEIPTDATE)             AS L_SHIP_DELAY_DAYS
        FROM TPCH_ANALYTICS_DB.STAGING.STR_LINEITEM_BRONZE l
        LEFT JOIN TPCH_ANALYTICS_DB.STAGING.PART     p ON l.L_PARTKEY = p.P_PARTKEY
        LEFT JOIN TPCH_ANALYTICS_DB.STAGING.SUPPLIER s ON l.L_SUPPKEY = s.S_SUPPKEY
        WHERE l.L_ORDERKEY IS NOT NULL
          AND l.L_LINENUMBER IS NOT NULL
        QUALIFY ROW_NUMBER() OVER (PARTITION BY l.L_ORDERKEY, l.L_LINENUMBER
                                   ORDER BY l._LOADED_AT DESC, l._SOURCE_FILE DESC) = 1
    ) AS src
    ON  tgt.L_ORDERKEY   = src.L_ORDERKEY
    AND tgt.L_LINENUMBER = src.L_LINENUMBER
    WHEN MATCHED THEN UPDATE SET
        tgt.L_PARTKEY         = src.L_PARTKEY,
        tgt.L_PART_NAME       = src.L_PART_NAME,
        tgt.L_PART_TYPE       = src.L_PART_TYPE,
        tgt.L_SUPPKEY         = src.L_SUPPKEY,
        tgt.L_SUPPLIER_NAME   = src.L_SUPPLIER_NAME,
        tgt.L_QUANTITY        = src.L_QUANTITY,
        tgt.L_EXTENDEDPRICE   = src.L_EXTENDEDPRICE,
        tgt.L_DISCOUNT        = src.L_DISCOUNT,
        tgt.L_TAX             = src.L_TAX,
        tgt.L_RETURNFLAG      = src.L_RETURNFLAG,
        tgt.L_LINESTATUS      = src.L_LINESTATUS,
        tgt.L_SHIPDATE        = src.L_SHIPDATE,
        tgt.L_COMMITDATE      = src.L_COMMITDATE,
        tgt.L_RECEIPTDATE     = src.L_RECEIPTDATE,
        tgt.L_SHIPINSTRUCT    = src.L_SHIPINSTRUCT,
        tgt.L_SHIPMODE        = src.L_SHIPMODE,
        tgt.L_COMMENT         = src.L_COMMENT,
        tgt.L_NET_PRICE       = src.L_NET_PRICE,
        tgt.L_FINAL_PRICE     = src.L_FINAL_PRICE,
        tgt.L_SHIP_DELAY_DAYS = src.L_SHIP_DELAY_DAYS,
        tgt.LOAD_TIMESTAMP    = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN INSERT (
        L_ORDERKEY, L_LINENUMBER, L_PARTKEY, L_PART_NAME, L_PART_TYPE, L_SUPPKEY, L_SUPPLIER_NAME,
        L_QUANTITY, L_EXTENDEDPRICE, L_DISCOUNT, L_TAX, L_RETURNFLAG, L_LINESTATUS,
        L_SHIPDATE, L_COMMITDATE, L_RECEIPTDATE, L_SHIPINSTRUCT, L_SHIPMODE, L_COMMENT,
        L_NET_PRICE, L_FINAL_PRICE, L_SHIP_DELAY_DAYS, LOAD_TIMESTAMP)
    VALUES (
        src.L_ORDERKEY, src.L_LINENUMBER, src.L_PARTKEY, src.L_PART_NAME, src.L_PART_TYPE, src.L_SUPPKEY, src.L_SUPPLIER_NAME,
        src.L_QUANTITY, src.L_EXTENDEDPRICE, src.L_DISCOUNT, src.L_TAX, src.L_RETURNFLAG, src.L_LINESTATUS,
        src.L_SHIPDATE, src.L_COMMITDATE, src.L_RECEIPTDATE, src.L_SHIPINSTRUCT, src.L_SHIPMODE, src.L_COMMENT,
        src.L_NET_PRICE, src.L_FINAL_PRICE, src.L_SHIP_DELAY_DAYS, CURRENT_TIMESTAMP());

    rows_affected := SQLROWCOUNT;
    RETURN 'LINEITEM_SILVER rows inserted/updated: ' || rows_affected;
END;
$$;

-- ---------- Silver -> Gold : CUSTOMER_LTV --------------------------------------
CREATE OR REPLACE PROCEDURE REPORTS.SP_CALCULATE_CUSTOMER_LTV()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    rows_affected INTEGER DEFAULT 0;
BEGIN
    INSERT OVERWRITE INTO TPCH_ANALYTICS_DB.REPORTS.CUSTOMER_LTV (
        C_CUSTKEY, C_NAME, C_NATION_NAME, C_REGION_NAME, C_MKTSEGMENT,
        TOTAL_ORDERS, TOTAL_SPENT, AVG_ORDER_VALUE, FIRST_ORDER_DATE, LAST_ORDER_DATE,
        CUSTOMER_TENURE_DAYS, CUSTOMER_TIER, IS_ACTIVE, LOAD_TIMESTAMP)
    SELECT
        cs.C_CUSTKEY,
        cs.C_NAME,
        cs.C_NATION_NAME,
        cs.C_REGION_NAME,
        cs.C_MKTSEGMENT,
        COUNT(os.O_ORDERKEY)                                              AS TOTAL_ORDERS,
        COALESCE(SUM(os.O_TOTALPRICE), 0)                                 AS TOTAL_SPENT,
        COALESCE(ROUND(AVG(os.O_TOTALPRICE), 2), 0)                       AS AVG_ORDER_VALUE,
        MIN(os.O_ORDERDATE)                                               AS FIRST_ORDER_DATE,
        MAX(os.O_ORDERDATE)                                               AS LAST_ORDER_DATE,
        COALESCE(DATEDIFF('day', MIN(os.O_ORDERDATE), MAX(os.O_ORDERDATE)), 0) AS CUSTOMER_TENURE_DAYS,
        -- Customer tier based on total spending
        CASE
            WHEN COALESCE(SUM(os.O_TOTALPRICE), 0) >= 500000 THEN 'VIP'
            WHEN COALESCE(SUM(os.O_TOTALPRICE), 0) >= 200000 THEN 'GOLD'
            WHEN COALESCE(SUM(os.O_TOTALPRICE), 0) >= 100000 THEN 'SILVER'
            WHEN COALESCE(SUM(os.O_TOTALPRICE), 0) >=  50000 THEN 'BRONZE'
            ELSE 'STANDARD'
        END                                                               AS CUSTOMER_TIER,
        -- Active if order in last 90 days.
        -- NB: TPC-H order dates end in 1998, so only customers with new
        -- (incremental) orders will be active.
        COALESCE(MAX(os.O_ORDERDATE) >= DATEADD('day', -90, CURRENT_DATE()), FALSE) AS IS_ACTIVE,
        CURRENT_TIMESTAMP()                                               AS LOAD_TIMESTAMP
    FROM TPCH_ANALYTICS_DB.ANALYTICS.CUSTOMER_SILVER cs
    LEFT JOIN TPCH_ANALYTICS_DB.ANALYTICS.ORDERS_SILVER os
           ON cs.C_CUSTKEY = os.O_CUSTKEY
    GROUP BY cs.C_CUSTKEY, cs.C_NAME, cs.C_NATION_NAME, cs.C_REGION_NAME, cs.C_MKTSEGMENT;

    rows_affected := SQLROWCOUNT;
    RETURN 'CUSTOMER_LTV rebuilt, rows: ' || rows_affected;
END;
$$;

-- ---------- Silver -> Gold : DAILY_SALES_SUMMARY -------------------------------
CREATE OR REPLACE PROCEDURE REPORTS.SP_CALCULATE_DAILY_SALES()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    rows_affected INTEGER DEFAULT 0;
BEGIN
    INSERT OVERWRITE INTO TPCH_ANALYTICS_DB.REPORTS.DAILY_SALES_SUMMARY (
        SUMMARY_DATE, ORDER_YEAR, ORDER_MONTH, ORDER_QUARTER, TOTAL_ORDERS, TOTAL_CUSTOMERS,
        TOTAL_REVENUE, AVG_ORDER_VALUE, MIN_ORDER_VALUE, MAX_ORDER_VALUE, LOAD_TIMESTAMP)
    SELECT
        O_ORDERDATE                        AS SUMMARY_DATE,
        YEAR(O_ORDERDATE)                  AS ORDER_YEAR,
        MONTH(O_ORDERDATE)                 AS ORDER_MONTH,
        QUARTER(O_ORDERDATE)               AS ORDER_QUARTER,
        COUNT(*)                           AS TOTAL_ORDERS,
        COUNT(DISTINCT O_CUSTKEY)          AS TOTAL_CUSTOMERS,
        SUM(O_TOTALPRICE)                  AS TOTAL_REVENUE,
        ROUND(AVG(O_TOTALPRICE), 2)        AS AVG_ORDER_VALUE,
        MIN(O_TOTALPRICE)                  AS MIN_ORDER_VALUE,
        MAX(O_TOTALPRICE)                  AS MAX_ORDER_VALUE,
        CURRENT_TIMESTAMP()                AS LOAD_TIMESTAMP
    FROM TPCH_ANALYTICS_DB.ANALYTICS.ORDERS_SILVER
    GROUP BY O_ORDERDATE;

    rows_affected := SQLROWCOUNT;
    RETURN 'DAILY_SALES_SUMMARY rebuilt, rows: ' || rows_affected;
END;
$$;

SHOW PROCEDURES IN DATABASE TPCH_ANALYTICS_DB;


/* -----------------------------------------------------------------------------
   2.5 TASKS (automation)
   All tasks of a DAG must be in the same schema and have the same owner.
   Child tasks run only when the root runs, and the root runs only when at
   least one Bronze stream has new rows -> no credits wasted when idle.
   ----------------------------------------------------------------------------- */

-- Suspend the root first if it already exists (children cannot be changed while the DAG is running)
ALTER TASK IF EXISTS ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS SUSPEND;

-- Task 1: Bronze -> Silver (Orders) – ROOT
CREATE OR REPLACE TASK ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS
    WAREHOUSE = TPCH_WH
    SCHEDULE  = '5 MINUTE'
    COMMENT   = 'Root: Bronze ORDERS stream -> ORDERS_SILVER'
WHEN
    SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_ORDERS_BRONZE')
 OR SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_CUSTOMER_BRONZE')
 OR SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_LINEITEM_BRONZE')
AS
    CALL TPCH_ANALYTICS_DB.ANALYTICS.SP_BRONZE_TO_SILVER_ORDERS();

-- Task 2: Bronze -> Silver (Customers)
CREATE OR REPLACE TASK ANALYTICS.TASK_BRONZE_TO_SILVER_CUSTOMERS
    WAREHOUSE = TPCH_WH
    COMMENT   = 'Bronze CUSTOMER stream -> CUSTOMER_SILVER'
    AFTER ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS
AS
    CALL TPCH_ANALYTICS_DB.ANALYTICS.SP_BRONZE_TO_SILVER_CUSTOMERS();

-- Task 2b: Bronze -> Silver (Lineitem)
CREATE OR REPLACE TASK ANALYTICS.TASK_BRONZE_TO_SILVER_LINEITEM
    WAREHOUSE = TPCH_WH
    COMMENT   = 'Bronze LINEITEM stream -> LINEITEM_SILVER'
    AFTER ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS
AS
    CALL TPCH_ANALYTICS_DB.ANALYTICS.SP_BRONZE_TO_SILVER_LINEITEM();

-- Task 3: Silver -> Gold (Customer LTV) – needs both Orders and Customers
CREATE OR REPLACE TASK ANALYTICS.TASK_SILVER_TO_GOLD_CUSTOMER_LTV
    WAREHOUSE = TPCH_WH
    COMMENT   = 'ORDERS_SILVER + CUSTOMER_SILVER -> CUSTOMER_LTV'
    AFTER ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS, ANALYTICS.TASK_BRONZE_TO_SILVER_CUSTOMERS
AS
    CALL TPCH_ANALYTICS_DB.REPORTS.SP_CALCULATE_CUSTOMER_LTV();

-- Task 4: Silver -> Gold (Daily Sales Summary)
CREATE OR REPLACE TASK ANALYTICS.TASK_SILVER_TO_GOLD_DAILY_SALES
    WAREHOUSE = TPCH_WH
    COMMENT   = 'ORDERS_SILVER -> DAILY_SALES_SUMMARY'
    AFTER ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS
AS
    CALL TPCH_ANALYTICS_DB.REPORTS.SP_CALCULATE_DAILY_SALES();

-- Tasks are created SUSPENDED: resume all children + the root in one call
SELECT SYSTEM$TASK_DEPENDENTS_ENABLE('TPCH_ANALYTICS_DB.ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS');

-- Check task status
SHOW TASKS IN SCHEMA ANALYTICS;
SELECT "name", "state", "schedule", "predecessors"     -- SHOW output columns are lowercase -> quote them
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

SELECT *
FROM TABLE(INFORMATION_SCHEMA.TASK_DEPENDENTS(
        TASK_NAME => 'TPCH_ANALYTICS_DB.ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS', RECURSIVE => TRUE));

-- INITIAL LOAD: start the DAG now instead of waiting up to 5 minutes.
-- (The streams already contain all existing rows because of SHOW_INITIAL_ROWS.)
-- LINEITEM has 6M rows: the first run takes a few minutes on XSMALL.
EXECUTE TASK ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS;

-- Alternative for debugging: call the procedures manually in DAG order
-- CALL ANALYTICS.SP_BRONZE_TO_SILVER_ORDERS();
-- CALL ANALYTICS.SP_BRONZE_TO_SILVER_CUSTOMERS();
-- CALL ANALYTICS.SP_BRONZE_TO_SILVER_LINEITEM();
-- CALL REPORTS.SP_CALCULATE_CUSTOMER_LTV();
-- CALL REPORTS.SP_CALCULATE_DAILY_SALES();

-- After the run finishes (watch TEST 4 below), check the layers
SELECT 'ORDERS_SILVER' AS LAYER_TABLE, COUNT(*) AS ROW_COUNT FROM ANALYTICS.ORDERS_SILVER
UNION ALL SELECT 'CUSTOMER_SILVER',     COUNT(*) FROM ANALYTICS.CUSTOMER_SILVER
UNION ALL SELECT 'LINEITEM_SILVER',     COUNT(*) FROM ANALYTICS.LINEITEM_SILVER
UNION ALL SELECT 'CUSTOMER_LTV',        COUNT(*) FROM REPORTS.CUSTOMER_LTV
UNION ALL SELECT 'DAILY_SALES_SUMMARY', COUNT(*) FROM REPORTS.DAILY_SALES_SUMMARY;


/* =============================================================================
   2.6 MONITOR AND TEST THE PIPELINE
   ============================================================================= */

-- ==========================================================================
-- TEST 1: Simulate incremental data loading into the Bronze layer
-- ==========================================================================
-- 1. Prepare new data files and put them in the stage.
--    Batch 001 (generated with SQL so it works in Snowsight; with SnowSQL you
--    could also PUT your own CSV files into the same folders):
--      * customer: 3 NEW customers (150001-150003) + 1 CHANGED customer (#1, new account balance)
--      * orders  : 15 NEW orders (keys 6000001-6000039, copies of orders 1-39 dated in the
--                  last 30 days) + 1 DUPLICATE row of order 6000001 (tests dedup)
--      * lineitem: the line items of those 15 orders

COPY INTO @STAGING.TPCH_DATA_STAGE/customer/customer_batch_001.csv.gz
FROM (
    SELECT * FROM VALUES
        (150001, 'Customer#000150001', 'Le Loi Street 12',      21, '31-555-010-0001', 5500.00,  'AUTOMOBILE', 'new customer - batch 001'),
        (150002, 'Customer#000150002', 'Unter den Linden 5',     7, '17-555-010-0002', 12000.50, 'BUILDING',   'new customer - batch 001'),
        (150003, 'Customer#000150003', 'Rue de Rivoli 99',       6, '16-555-010-0003', -250.00,  'MACHINERY',  'new customer - batch 001')
    UNION ALL
    SELECT C_CUSTKEY, C_NAME, C_ADDRESS, C_NATIONKEY, C_PHONE, 99999.99, C_MKTSEGMENT,
           'acctbal UPDATED - batch 001'
    FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.CUSTOMER
    WHERE C_CUSTKEY = 1
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @STAGING.TPCH_DATA_STAGE/orders/orders_batch_001.csv.gz
FROM (
    SELECT O_ORDERKEY + 6000000                                   AS O_ORDERKEY,
           CASE MOD(O_ORDERKEY, 4) WHEN 0 THEN 150001 WHEN 1 THEN 150002
                                   WHEN 2 THEN 150003 ELSE 1 END  AS O_CUSTKEY,
           'O'                                                    AS O_ORDERSTATUS,
           O_TOTALPRICE,
           DATEADD('day', -MOD(O_ORDERKEY, 30), CURRENT_DATE())   AS O_ORDERDATE,
           O_ORDERPRIORITY, O_CLERK, O_SHIPPRIORITY,
           'incremental batch 001'                                AS O_COMMENT
    FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS
    WHERE O_ORDERKEY < 40
    UNION ALL   -- duplicate row on purpose
    SELECT 6000001, 150002, 'O', O_TOTALPRICE, DATEADD('day', -1, CURRENT_DATE()),
           O_ORDERPRIORITY, O_CLERK, O_SHIPPRIORITY, 'DUPLICATE row - batch 001'
    FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS
    WHERE O_ORDERKEY = 1
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @STAGING.TPCH_DATA_STAGE/lineitem/lineitem_batch_001.csv.gz
FROM (
    SELECT l.L_ORDERKEY + 6000000, l.L_PARTKEY, l.L_SUPPKEY, l.L_LINENUMBER, l.L_QUANTITY,
           l.L_EXTENDEDPRICE, l.L_DISCOUNT, l.L_TAX, 'N', 'O',
           DATEADD('day', d.SHIFT_DAYS, l.L_SHIPDATE),
           DATEADD('day', d.SHIFT_DAYS, l.L_COMMITDATE),
           DATEADD('day', d.SHIFT_DAYS, l.L_RECEIPTDATE),
           l.L_SHIPINSTRUCT, l.L_SHIPMODE, 'incremental batch 001'
    FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM l
    JOIN (SELECT O_ORDERKEY,
                 DATEDIFF('day', O_ORDERDATE, DATEADD('day', -MOD(O_ORDERKEY, 30), CURRENT_DATE())) AS SHIFT_DAYS
          FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS
          WHERE O_ORDERKEY < 40) d
      ON l.L_ORDERKEY = d.O_ORDERKEY
)
FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

LIST @STAGING.TPCH_DATA_STAGE PATTERN = '.*batch_001.*';

-- 2. Run COPY INTO to load the data into the Bronze tables.
--    Same statements as Part 1: Snowflake's load metadata skips files that were
--    already loaded, so ONLY the new batch files are picked up.
COPY INTO STAGING.CUSTOMER (C_CUSTKEY, C_NAME, C_ADDRESS, C_NATIONKEY, C_PHONE, C_ACCTBAL,
                            C_MKTSEGMENT, C_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, METADATA$FILENAME
      FROM @STAGING.TPCH_DATA_STAGE/customer/ t)
FILE_FORMAT = (FORMAT_NAME = 'STAGING.FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';

COPY INTO STAGING.ORDERS (O_ORDERKEY, O_CUSTKEY, O_ORDERSTATUS, O_TOTALPRICE, O_ORDERDATE,
                          O_ORDERPRIORITY, O_CLERK, O_SHIPPRIORITY, O_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, t.$9, METADATA$FILENAME
      FROM @STAGING.TPCH_DATA_STAGE/orders/ t)
FILE_FORMAT = (FORMAT_NAME = 'STAGING.FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';

COPY INTO STAGING.LINEITEM (L_ORDERKEY, L_PARTKEY, L_SUPPKEY, L_LINENUMBER, L_QUANTITY, L_EXTENDEDPRICE,
                            L_DISCOUNT, L_TAX, L_RETURNFLAG, L_LINESTATUS, L_SHIPDATE, L_COMMITDATE,
                            L_RECEIPTDATE, L_SHIPINSTRUCT, L_SHIPMODE, L_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, t.$9, t.$10, t.$11, t.$12,
             t.$13, t.$14, t.$15, t.$16, METADATA$FILENAME
      FROM @STAGING.TPCH_DATA_STAGE/lineitem/ t)
FILE_FORMAT = (FORMAT_NAME = 'STAGING.FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';


-- ==========================================================================
-- TEST 2: Check that the Streams captured the changes
-- ==========================================================================
SELECT SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_ORDERS_BRONZE')   AS ORDERS_HAS_DATA,
       SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_CUSTOMER_BRONZE') AS CUSTOMER_HAS_DATA,
       SYSTEM$STREAM_HAS_DATA('TPCH_ANALYTICS_DB.STAGING.STR_LINEITEM_BRONZE') AS LINEITEM_HAS_DATA;

-- SELECT on a stream does NOT consume it (only DML does)
SELECT 'STR_ORDERS_BRONZE'   AS STREAM_NAME, COUNT(*) AS PENDING_ROWS FROM STAGING.STR_ORDERS_BRONZE
UNION ALL SELECT 'STR_CUSTOMER_BRONZE',  COUNT(*) FROM STAGING.STR_CUSTOMER_BRONZE
UNION ALL SELECT 'STR_LINEITEM_BRONZE',  COUNT(*) FROM STAGING.STR_LINEITEM_BRONZE;
-- Expected: 16 orders rows (15 + 1 duplicate), 4 customer rows, lineitems of the 15 orders

SELECT O_ORDERKEY, O_CUSTKEY, O_ORDERDATE, O_COMMENT, _SOURCE_FILE,
       METADATA$ACTION, METADATA$ISUPDATE, METADATA$ROW_ID
FROM STAGING.STR_ORDERS_BRONZE
ORDER BY O_ORDERKEY
LIMIT 20;


-- ==========================================================================
-- TEST 3: Verify the data flowed through the pipeline
-- ==========================================================================
-- Either wait for the next scheduled run (<= 5 min) or trigger it now:
EXECUTE TASK ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS;
-- ... wait until TEST 4 shows all 5 tasks SUCCEEDED, then:

-- (a) Silver layer updated: new orders present, duplicate collapsed to 1 row
SELECT O_ORDERKEY, O_CUSTKEY, O_ORDERSTATUS_DESC, O_ORDERDATE, O_ORDER_YEAR, O_ORDER_QUARTER,
       O_PRIORITY_RANK, O_CLERK_ID, SOURCE_FILE, FIRST_LOADED_AT, LAST_UPDATED_AT
FROM ANALYTICS.ORDERS_SILVER
WHERE O_ORDERKEY > 6000000
ORDER BY O_ORDERKEY;

SELECT COUNT(*) AS ROWS_FOR_6000001 FROM ANALYTICS.ORDERS_SILVER WHERE O_ORDERKEY = 6000001;  -- expected 1

-- New + updated customers (customer #1 now has acctbal 99999.99)
SELECT C_CUSTKEY, C_NAME, C_NATION_NAME, C_REGION_NAME, C_ACCTBAL, C_COMMENT, LOAD_TIMESTAMP
FROM ANALYTICS.CUSTOMER_SILVER
WHERE C_CUSTKEY IN (1, 150001, 150002, 150003)
ORDER BY C_CUSTKEY;

SELECT L_ORDERKEY, L_LINENUMBER, L_PART_NAME, L_SUPPLIER_NAME, L_NET_PRICE, L_FINAL_PRICE, L_SHIP_DELAY_DAYS
FROM ANALYTICS.LINEITEM_SILVER
WHERE L_ORDERKEY > 6000000
ORDER BY L_ORDERKEY, L_LINENUMBER
LIMIT 20;

-- (b) Streams consumed -> back to empty
SELECT 'STR_ORDERS_BRONZE'   AS STREAM_NAME, COUNT(*) AS PENDING_ROWS FROM STAGING.STR_ORDERS_BRONZE
UNION ALL SELECT 'STR_CUSTOMER_BRONZE',  COUNT(*) FROM STAGING.STR_CUSTOMER_BRONZE
UNION ALL SELECT 'STR_LINEITEM_BRONZE',  COUNT(*) FROM STAGING.STR_LINEITEM_BRONZE;   -- expected all 0

-- (c) Gold layer metrics updated: the new customers are now ACTIVE
SELECT C_CUSTKEY, C_NAME, C_NATION_NAME, TOTAL_ORDERS, TOTAL_SPENT, LAST_ORDER_DATE,
       CUSTOMER_TIER, IS_ACTIVE, LOAD_TIMESTAMP
FROM REPORTS.CUSTOMER_LTV
WHERE C_CUSTKEY IN (1, 150001, 150002, 150003)
ORDER BY C_CUSTKEY;

SELECT *
FROM REPORTS.DAILY_SALES_SUMMARY
WHERE SUMMARY_DATE >= DATEADD('day', -31, CURRENT_DATE())
ORDER BY SUMMARY_DATE DESC;


-- ==========================================================================
-- TEST 4: Monitor task execution history
-- ==========================================================================
SELECT NAME, STATE, SCHEDULED_TIME, QUERY_START_TIME, COMPLETED_TIME,
       DATEDIFF('second', QUERY_START_TIME, COMPLETED_TIME) AS DURATION_SEC,
       RETURN_VALUE, ERROR_MESSAGE
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
        SCHEDULED_TIME_RANGE_START => DATEADD('hour', -24, CURRENT_TIMESTAMP()),
        RESULT_LIMIT => 100))
WHERE DATABASE_NAME = 'TPCH_ANALYTICS_DB'
ORDER BY SCHEDULED_TIME DESC;

-- Runs that were SKIPPED (WHEN condition false = no new data) show the cost saving
SELECT STATE, COUNT(*) AS RUNS
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
        SCHEDULED_TIME_RANGE_START => DATEADD('hour', -24, CURRENT_TIMESTAMP())))
WHERE NAME = 'TASK_BRONZE_TO_SILVER_ORDERS'
GROUP BY STATE;


/* =============================================================================
   OPTIONAL (Bài 3): SNOWPIPE for future batches
   -----------------------------------------------------------------------------
   AUTO_INGEST = TRUE only works with EXTERNAL stages (S3/GCS/Azure + event
   notifications). For this INTERNAL stage, Snowpipe is triggered via the REST
   API (insertFiles) or ALTER PIPE ... REFRESH.
   Use EITHER the manual COPY INTO above OR the pipe for a given batch: pipes
   keep their own load history. (The Silver MERGE would still dedupe.)
   ============================================================================= */
CREATE OR REPLACE PIPE STAGING.PIPE_ORDERS
    AUTO_INGEST = FALSE
    COMMENT = 'Snowpipe: new ORDERS files -> Bronze ORDERS'
AS
COPY INTO STAGING.ORDERS (O_ORDERKEY, O_CUSTKEY, O_ORDERSTATUS, O_TOTALPRICE, O_ORDERDATE,
                          O_ORDERPRIORITY, O_CLERK, O_SHIPPRIORITY, O_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, t.$9, METADATA$FILENAME
      FROM @STAGING.TPCH_DATA_STAGE/orders_pipe/ t)          -- separate folder for pipe-loaded files
FILE_FORMAT = (FORMAT_NAME = 'STAGING.FF_TPCH_CSV');

-- Demo: write a new file to the pipe folder, then ask Snowpipe to pick it up
-- COPY INTO @STAGING.TPCH_DATA_STAGE/orders_pipe/orders_batch_002.csv.gz FROM (...) HEADER = TRUE SINGLE = TRUE;
-- ALTER PIPE STAGING.PIPE_ORDERS REFRESH;
SELECT SYSTEM$PIPE_STATUS('TPCH_ANALYTICS_DB.STAGING.PIPE_ORDERS');


/* -----------------------------------------------------------------------------
   COST CONTROL: suspend the DAG when you have finished testing
   (a root task without new data is skipped, but the scheduler keeps checking)
   ----------------------------------------------------------------------------- */
-- ALTER TASK ANALYTICS.TASK_BRONZE_TO_SILVER_ORDERS SUSPEND;
