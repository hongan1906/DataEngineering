/* =============================================================================
   TPC-H ANALYTICS PROJECT
   PART 1 – Environment setup, access control, stages, raw (Bronze) tables
   -----------------------------------------------------------------------------
   Run top -> bottom in a Snowsight SQL worksheet.
   Requires a user that has ACCOUNTADMIN, SECURITYADMIN and SYSADMIN
   (a trial account user has all three).

   Schema mapping used in the whole project (Medallion architecture):
     STAGING   = Bronze  (raw tables loaded from files)
     ANALYTICS = Silver  (cleaned & enriched)
     REPORTS   = Gold    (business metrics / KPIs)
     UDFS      = user-defined functions
   ============================================================================= */


/* -----------------------------------------------------------------------------
   1.1 ROLES & ROLE HIERARCHY
   VIEWER  ->  ANALYST  ->  DEVELOPER  ->  ADMIN  ->  SYSADMIN
   (each role inherits every privilege of the roles to its left)
   ----------------------------------------------------------------------------- */
USE ROLE SECURITYADMIN;

CREATE ROLE IF NOT EXISTS TPCH_ADMIN     COMMENT = 'Full control of the TPC-H analytics project';
CREATE ROLE IF NOT EXISTS TPCH_DEVELOPER COMMENT = 'Loads data, builds and runs the pipeline (Bronze/Silver/Gold)';
CREATE ROLE IF NOT EXISTS TPCH_ANALYST   COMMENT = 'Queries Silver + Gold, runs analytics, uses UDFs';
CREATE ROLE IF NOT EXISTS TPCH_VIEWER    COMMENT = 'Read-only access to final reports (Gold)';

GRANT ROLE TPCH_VIEWER    TO ROLE TPCH_ANALYST;
GRANT ROLE TPCH_ANALYST   TO ROLE TPCH_DEVELOPER;
GRANT ROLE TPCH_DEVELOPER TO ROLE TPCH_ADMIN;
GRANT ROLE TPCH_ADMIN     TO ROLE SYSADMIN;      -- best practice: custom roles roll up to SYSADMIN

-- Grant every project role to the current user so each one can be tested with USE ROLE
-- Quoted, so user names containing a dot (e.g. first.last) are not parsed as db.object
SET MY_USER = '"' || CURRENT_USER() || '"';
GRANT ROLE TPCH_ADMIN     TO USER IDENTIFIER($MY_USER);
GRANT ROLE TPCH_DEVELOPER TO USER IDENTIFIER($MY_USER);
GRANT ROLE TPCH_ANALYST   TO USER IDENTIFIER($MY_USER);
GRANT ROLE TPCH_VIEWER    TO USER IDENTIFIER($MY_USER);


/* -----------------------------------------------------------------------------
   Account-level privileges (only ACCOUNTADMIN can grant these)
   ----------------------------------------------------------------------------- */
USE ROLE ACCOUNTADMIN;

GRANT EXECUTE TASK ON ACCOUNT TO ROLE TPCH_DEVELOPER;                              -- needed to run Tasks (Part 2)
GRANT IMPORTED PRIVILEGES ON DATABASE SNOWFLAKE_SAMPLE_DATA TO ROLE TPCH_DEVELOPER; -- source of the TPC-H files (Option B below)


/* -----------------------------------------------------------------------------
   Warehouse + database (created by SYSADMIN, then handed over to TPCH_ADMIN)
   ----------------------------------------------------------------------------- */
USE ROLE SYSADMIN;

CREATE WAREHOUSE IF NOT EXISTS TPCH_WH
    WAREHOUSE_SIZE      = 'XSMALL'
    AUTO_SUSPEND        = 60          -- seconds; keeps credit usage low
    AUTO_RESUME         = TRUE
    INITIALLY_SUSPENDED = TRUE
    COMMENT             = 'Compute for the TPC-H analytics project';

CREATE DATABASE IF NOT EXISTS TPCH_ANALYTICS_DB COMMENT = 'TPC-H international sales analytics';

GRANT OWNERSHIP ON DATABASE TPCH_ANALYTICS_DB TO ROLE TPCH_ADMIN COPY CURRENT GRANTS;
GRANT ALL       ON WAREHOUSE TPCH_WH TO ROLE TPCH_ADMIN;
GRANT USAGE     ON WAREHOUSE TPCH_WH TO ROLE TPCH_VIEWER;   -- inherited by ANALYST, DEVELOPER, ADMIN


/* -----------------------------------------------------------------------------
   1.2 SCHEMAS + SCHEMA-LEVEL GRANTS
   ----------------------------------------------------------------------------- */
USE ROLE TPCH_ADMIN;
USE WAREHOUSE TPCH_WH;
USE DATABASE TPCH_ANALYTICS_DB;

CREATE SCHEMA IF NOT EXISTS STAGING   COMMENT = 'BRONZE - raw data loaded from files';
CREATE SCHEMA IF NOT EXISTS ANALYTICS COMMENT = 'SILVER - cleaned, deduplicated, enriched data';
CREATE SCHEMA IF NOT EXISTS REPORTS   COMMENT = 'GOLD - business metrics and final reports';
CREATE SCHEMA IF NOT EXISTS UDFS      COMMENT = 'User-defined functions (SQL & Python)';

-- Database usage for everyone in the project
GRANT USAGE ON DATABASE TPCH_ANALYTICS_DB TO ROLE TPCH_VIEWER;

-- VIEWER  : only the Gold layer
GRANT USAGE ON SCHEMA REPORTS TO ROLE TPCH_VIEWER;

-- ANALYST : Silver + Gold + UDFs (NOT the raw Bronze layer)
GRANT USAGE ON SCHEMA ANALYTICS TO ROLE TPCH_ANALYST;
GRANT USAGE ON SCHEMA UDFS      TO ROLE TPCH_ANALYST;

-- DEVELOPER : everything, including raw data, and may create pipeline objects
GRANT USAGE ON SCHEMA STAGING TO ROLE TPCH_DEVELOPER;

GRANT CREATE TABLE, CREATE VIEW, CREATE STAGE, CREATE FILE FORMAT, CREATE STREAM,
      CREATE TASK, CREATE PROCEDURE, CREATE FUNCTION, CREATE PIPE
   ON SCHEMA STAGING   TO ROLE TPCH_DEVELOPER;
GRANT CREATE TABLE, CREATE VIEW, CREATE STREAM, CREATE TASK, CREATE PROCEDURE, CREATE FUNCTION
   ON SCHEMA ANALYTICS TO ROLE TPCH_DEVELOPER;
GRANT CREATE TABLE, CREATE VIEW, CREATE PROCEDURE, CREATE FUNCTION
   ON SCHEMA REPORTS   TO ROLE TPCH_DEVELOPER;
GRANT CREATE FUNCTION, CREATE PROCEDURE
   ON SCHEMA UDFS      TO ROLE TPCH_DEVELOPER;

-- Future grants: objects created later by DEVELOPER become readable automatically
USE ROLE SECURITYADMIN;
GRANT SELECT ON FUTURE TABLES    IN SCHEMA TPCH_ANALYTICS_DB.REPORTS   TO ROLE TPCH_VIEWER;
GRANT SELECT ON FUTURE VIEWS     IN SCHEMA TPCH_ANALYTICS_DB.REPORTS   TO ROLE TPCH_VIEWER;
GRANT SELECT ON FUTURE TABLES    IN SCHEMA TPCH_ANALYTICS_DB.ANALYTICS TO ROLE TPCH_ANALYST;
GRANT SELECT ON FUTURE VIEWS     IN SCHEMA TPCH_ANALYTICS_DB.ANALYTICS TO ROLE TPCH_ANALYST;
GRANT USAGE  ON FUTURE FUNCTIONS IN SCHEMA TPCH_ANALYTICS_DB.UDFS      TO ROLE TPCH_ANALYST;
-- Deliberately NO grant on STAGING for ANALYST / VIEWER -> raw data stays with DEVELOPER/ADMIN.


/* -----------------------------------------------------------------------------
   1.3 FILE FORMAT + INTERNAL STAGE
   ----------------------------------------------------------------------------- */
USE ROLE TPCH_DEVELOPER;
USE WAREHOUSE TPCH_WH;
USE SCHEMA TPCH_ANALYTICS_DB.STAGING;

CREATE OR REPLACE FILE FORMAT FF_TPCH_CSV
    TYPE                           = CSV
    FIELD_DELIMITER                = ','
    SKIP_HEADER                    = 1          -- files have a header row (set 0 if yours do not)
    FIELD_OPTIONALLY_ENCLOSED_BY   = '"'        -- TPC-H comments contain commas
    NULL_IF                        = ('', 'NULL', '\\N')
    EMPTY_FIELD_AS_NULL            = TRUE
    TRIM_SPACE                     = TRUE
    DATE_FORMAT                    = 'YYYY-MM-DD'
    ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE
    COMMENT                        = 'CSV format for TPC-H data files';

CREATE OR REPLACE STAGE TPCH_DATA_STAGE
    FILE_FORMAT = FF_TPCH_CSV
    DIRECTORY   = (ENABLE = TRUE)
    COMMENT     = 'Internal stage holding TPC-H data files (one sub-folder per table)';

-- Stage grants: DEVELOPER owns the stage; ADMIN gets explicit read/write.
-- ANALYST / VIEWER get nothing -> they cannot see raw files.
GRANT READ, WRITE ON STAGE TPCH_DATA_STAGE TO ROLE TPCH_ADMIN;
GRANT USAGE       ON FILE FORMAT FF_TPCH_CSV TO ROLE TPCH_ADMIN;
SHOW GRANTS ON STAGE TPCH_DATA_STAGE;


/* -----------------------------------------------------------------------------
   1.4 RAW (BRONZE) TABLES
   ORDERS, CUSTOMER and LINEITEM get two extra audit columns
   (_SOURCE_FILE, _LOADED_AT) – used for lineage and deduplication in Part 2.
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE TABLE REGION (
    R_REGIONKEY NUMBER(38,0),
    R_NAME      VARCHAR(25),
    R_COMMENT   VARCHAR(152)
);

CREATE OR REPLACE TABLE NATION (
    N_NATIONKEY NUMBER(38,0),
    N_NAME      VARCHAR(25),
    N_REGIONKEY NUMBER(38,0),
    N_COMMENT   VARCHAR(152)
);

CREATE OR REPLACE TABLE CUSTOMER (
    C_CUSTKEY    NUMBER(38,0),
    C_NAME       VARCHAR(25),
    C_ADDRESS    VARCHAR(40),
    C_NATIONKEY  NUMBER(38,0),
    C_PHONE      VARCHAR(15),
    C_ACCTBAL    NUMBER(12,2),
    C_MKTSEGMENT VARCHAR(10),
    C_COMMENT    VARCHAR(117),
    _SOURCE_FILE VARCHAR(256),
    _LOADED_AT   TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE SUPPLIER (
    S_SUPPKEY   NUMBER(38,0),
    S_NAME      VARCHAR(25),
    S_ADDRESS   VARCHAR(40),
    S_NATIONKEY NUMBER(38,0),
    S_PHONE     VARCHAR(15),
    S_ACCTBAL   NUMBER(12,2),
    S_COMMENT   VARCHAR(101)
);

CREATE OR REPLACE TABLE PART (
    P_PARTKEY     NUMBER(38,0),
    P_NAME        VARCHAR(55),
    P_MFGR        VARCHAR(25),
    P_BRAND       VARCHAR(10),
    P_TYPE        VARCHAR(25),
    P_SIZE        NUMBER(38,0),
    P_CONTAINER   VARCHAR(10),
    P_RETAILPRICE NUMBER(12,2),
    P_COMMENT     VARCHAR(23)
);

CREATE OR REPLACE TABLE PARTSUPP (
    PS_PARTKEY    NUMBER(38,0),
    PS_SUPPKEY    NUMBER(38,0),
    PS_AVAILQTY   NUMBER(38,0),
    PS_SUPPLYCOST NUMBER(12,2),
    PS_COMMENT    VARCHAR(199)
);

CREATE OR REPLACE TABLE ORDERS (
    O_ORDERKEY      NUMBER(38,0),
    O_CUSTKEY       NUMBER(38,0),
    O_ORDERSTATUS   VARCHAR(1),
    O_TOTALPRICE    NUMBER(12,2),
    O_ORDERDATE     DATE,
    O_ORDERPRIORITY VARCHAR(15),
    O_CLERK         VARCHAR(15),
    O_SHIPPRIORITY  NUMBER(38,0),
    O_COMMENT       VARCHAR(79),
    _SOURCE_FILE    VARCHAR(256),
    _LOADED_AT      TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE LINEITEM (
    L_ORDERKEY      NUMBER(38,0),
    L_PARTKEY       NUMBER(38,0),
    L_SUPPKEY       NUMBER(38,0),
    L_LINENUMBER    NUMBER(38,0),
    L_QUANTITY      NUMBER(12,2),
    L_EXTENDEDPRICE NUMBER(12,2),
    L_DISCOUNT      NUMBER(12,2),
    L_TAX           NUMBER(12,2),
    L_RETURNFLAG    VARCHAR(1),
    L_LINESTATUS    VARCHAR(1),
    L_SHIPDATE      DATE,
    L_COMMITDATE    DATE,
    L_RECEIPTDATE   DATE,
    L_SHIPINSTRUCT  VARCHAR(25),
    L_SHIPMODE      VARCHAR(10),
    L_COMMENT       VARCHAR(44),
    _SOURCE_FILE    VARCHAR(256),
    _LOADED_AT      TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);


/* -----------------------------------------------------------------------------
   1.5 LOAD DATA: FILES -> STAGE -> TABLES
   Files are organised in one folder per table:
       @TPCH_DATA_STAGE/region/   nation/   customer/   supplier/
                        part/     partsupp/ orders/     lineitem/
   Pick ONE option for steps 1–2.
   ----------------------------------------------------------------------------- */

-- ---- OPTION A: upload the CSV files you were given --------------------------
-- PUT only works from SnowSQL / Snowflake CLI (not in a Snowsight worksheet).
-- In Snowsight you can instead use: Data » Databases » TPCH_ANALYTICS_DB »
-- STAGING » Stages » TPCH_DATA_STAGE » "+ Files", and type the folder path.
--
-- PUT file:///path/to/tpch/region.csv   @TPCH_DATA_STAGE/region/   AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/nation.csv   @TPCH_DATA_STAGE/nation/   AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/customer.csv @TPCH_DATA_STAGE/customer/ AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/supplier.csv @TPCH_DATA_STAGE/supplier/ AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/part.csv     @TPCH_DATA_STAGE/part/     AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/partsupp.csv @TPCH_DATA_STAGE/partsupp/ AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/orders.csv   @TPCH_DATA_STAGE/orders/   AUTO_COMPRESS = TRUE;
-- PUT file:///path/to/tpch/lineitem.csv @TPCH_DATA_STAGE/lineitem/ AUTO_COMPRESS = TRUE;

-- ---- OPTION B: create the CSV files in the stage from SNOWFLAKE_SAMPLE_DATA --
-- (no download needed – unloads TPCH_SF1 to gzip'd CSV files with header)
COPY INTO @TPCH_DATA_STAGE/region/region_     FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.REGION
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/nation/nation_     FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.NATION
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/customer/customer_ FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.CUSTOMER
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/supplier/supplier_ FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.SUPPLIER
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/part/part_         FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.PART
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/partsupp/partsupp_ FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.PARTSUPP
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/orders/orders_     FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;
COPY INTO @TPCH_DATA_STAGE/lineitem/lineitem_ FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM
    FILE_FORMAT = (TYPE = CSV FIELD_OPTIONALLY_ENCLOSED_BY = '"' COMPRESSION = GZIP) HEADER = TRUE OVERWRITE = TRUE;

-- ---- STEP 3: verify the files in the stage ----------------------------------
LIST @TPCH_DATA_STAGE;

SELECT SPLIT_PART(RELATIVE_PATH, '/', 1) AS TABLE_FOLDER,
       COUNT(*)                          AS FILE_COUNT,
       ROUND(SUM(SIZE) / 1024 / 1024, 2) AS SIZE_MB
FROM DIRECTORY(@TPCH_DATA_STAGE)
GROUP BY 1
ORDER BY 1;
-- (if the directory table looks empty: ALTER STAGE TPCH_DATA_STAGE REFRESH;)

-- Peek inside a file before loading
SELECT $1, $2, $3, $4, $5 FROM @TPCH_DATA_STAGE/orders/ (FILE_FORMAT => 'FF_TPCH_CSV') LIMIT 5;

-- ---- STEP 4: COPY INTO tables ----------------------------------------------
-- Optional: validate first without loading
COPY INTO REGION FROM @TPCH_DATA_STAGE/region/ FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') VALIDATION_MODE = RETURN_ERRORS;

COPY INTO REGION   FROM @TPCH_DATA_STAGE/region/   FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';
COPY INTO NATION   FROM @TPCH_DATA_STAGE/nation/   FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';
COPY INTO SUPPLIER FROM @TPCH_DATA_STAGE/supplier/ FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';
COPY INTO PART     FROM @TPCH_DATA_STAGE/part/     FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';
COPY INTO PARTSUPP FROM @TPCH_DATA_STAGE/partsupp/ FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';

-- Tables with audit columns: COPY with transformation captures the file name.
-- _LOADED_AT is filled by its DEFAULT.
-- These three statements are re-used in Part 2: COPY only loads files it has not loaded before.
COPY INTO CUSTOMER (C_CUSTKEY, C_NAME, C_ADDRESS, C_NATIONKEY, C_PHONE, C_ACCTBAL,
                    C_MKTSEGMENT, C_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, METADATA$FILENAME
      FROM @TPCH_DATA_STAGE/customer/ t)
FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';

COPY INTO ORDERS (O_ORDERKEY, O_CUSTKEY, O_ORDERSTATUS, O_TOTALPRICE, O_ORDERDATE,
                  O_ORDERPRIORITY, O_CLERK, O_SHIPPRIORITY, O_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, t.$9, METADATA$FILENAME
      FROM @TPCH_DATA_STAGE/orders/ t)
FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';

COPY INTO LINEITEM (L_ORDERKEY, L_PARTKEY, L_SUPPKEY, L_LINENUMBER, L_QUANTITY, L_EXTENDEDPRICE,
                    L_DISCOUNT, L_TAX, L_RETURNFLAG, L_LINESTATUS, L_SHIPDATE, L_COMMITDATE,
                    L_RECEIPTDATE, L_SHIPINSTRUCT, L_SHIPMODE, L_COMMENT, _SOURCE_FILE)
FROM (SELECT t.$1, t.$2, t.$3, t.$4, t.$5, t.$6, t.$7, t.$8, t.$9, t.$10, t.$11, t.$12,
             t.$13, t.$14, t.$15, t.$16, METADATA$FILENAME
      FROM @TPCH_DATA_STAGE/lineitem/ t)
FILE_FORMAT = (FORMAT_NAME = 'FF_TPCH_CSV') ON_ERROR = 'ABORT_STATEMENT';


/* -----------------------------------------------------------------------------
   1.6 VERIFY DATA + ACCESS CONTROL
   ----------------------------------------------------------------------------- */

-- (a) Row count per table vs the original source and the expected TPC-H SF1 size
SELECT t.TABLE_NAME, t.LOADED_ROWS, t.SOURCE_ROWS, t.EXPECTED_ROWS,
       IFF(t.LOADED_ROWS = t.SOURCE_ROWS, 'OK', 'MISMATCH') AS STATUS
FROM (
    SELECT 'REGION'   AS TABLE_NAME, (SELECT COUNT(*) FROM REGION)   AS LOADED_ROWS, (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.REGION)   AS SOURCE_ROWS,         5 AS EXPECTED_ROWS UNION ALL
    SELECT 'NATION',                 (SELECT COUNT(*) FROM NATION),                 (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.NATION),                    25 UNION ALL
    SELECT 'CUSTOMER',               (SELECT COUNT(*) FROM CUSTOMER),               (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.CUSTOMER),             150000 UNION ALL
    SELECT 'SUPPLIER',               (SELECT COUNT(*) FROM SUPPLIER),               (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.SUPPLIER),              10000 UNION ALL
    SELECT 'PART',                   (SELECT COUNT(*) FROM PART),                   (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.PART),                 200000 UNION ALL
    SELECT 'PARTSUPP',               (SELECT COUNT(*) FROM PARTSUPP),               (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.PARTSUPP),             800000 UNION ALL
    SELECT 'ORDERS',                 (SELECT COUNT(*) FROM ORDERS),                 (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS),              1500000 UNION ALL
    SELECT 'LINEITEM',               (SELECT COUNT(*) FROM LINEITEM),               (SELECT COUNT(*) FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM),            6001215
) t
ORDER BY t.LOADED_ROWS;
-- Note: with Option A, compare LOADED_ROWS with the line count of each file instead (see (b)).

-- (b) Per-file load result: rows parsed in the file vs rows loaded
SELECT TABLE_NAME, FILE_NAME, ROW_PARSED, ROW_COUNT AS ROWS_LOADED, ERROR_COUNT, STATUS, LAST_LOAD_TIME
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(TABLE_NAME => 'ORDERS',
                                           START_TIME => DATEADD('hour', -24, CURRENT_TIMESTAMP())))
UNION ALL
SELECT TABLE_NAME, FILE_NAME, ROW_PARSED, ROW_COUNT, ERROR_COUNT, STATUS, LAST_LOAD_TIME
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(TABLE_NAME => 'LINEITEM',
                                           START_TIME => DATEADD('hour', -24, CURRENT_TIMESTAMP())))
ORDER BY TABLE_NAME, FILE_NAME;

-- (c) Database structure (screenshot)
SELECT TABLE_SCHEMA, TABLE_NAME, TABLE_TYPE, ROW_COUNT, ROUND(BYTES / 1024 / 1024, 1) AS SIZE_MB
FROM TPCH_ANALYTICS_DB.INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA <> 'INFORMATION_SCHEMA'
ORDER BY TABLE_SCHEMA, TABLE_NAME;

-- (d) Roles and grants (screenshot)
USE ROLE SECURITYADMIN;
SHOW ROLES LIKE 'TPCH%';
SHOW GRANTS TO ROLE TPCH_ADMIN;
SHOW GRANTS TO ROLE TPCH_DEVELOPER;
SHOW GRANTS TO ROLE TPCH_ANALYST;
SHOW GRANTS TO ROLE TPCH_VIEWER;
SHOW FUTURE GRANTS IN SCHEMA TPCH_ANALYTICS_DB.REPORTS;
SHOW FUTURE GRANTS IN SCHEMA TPCH_ANALYTICS_DB.ANALYTICS;

-- (e) Who can access RAW data? -> only TPCH_DEVELOPER and TPCH_ADMIN.
USE ROLE TPCH_DEVELOPER;
USE WAREHOUSE TPCH_WH;
SELECT COUNT(*) AS DEVELOPER_CAN_READ_RAW FROM TPCH_ANALYTICS_DB.STAGING.ORDERS;   -- works

-- Run these two lines on their own: they are EXPECTED to fail
-- ("Schema 'TPCH_ANALYTICS_DB.STAGING' does not exist or not authorized").
-- USE ROLE TPCH_ANALYST;
-- SELECT COUNT(*) FROM TPCH_ANALYTICS_DB.STAGING.ORDERS;

USE ROLE TPCH_DEVELOPER;
