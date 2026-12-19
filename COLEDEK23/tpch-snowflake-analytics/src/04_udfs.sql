/* =============================================================================
   TPC-H ANALYTICS PROJECT
   PART 4b – User-defined functions (SQL + Python)
   -----------------------------------------------------------------------------
   All UDFs live in schema UDFS. TPCH_ANALYST gets USAGE automatically through
   the future grant created in Part 1.
   ============================================================================= */

USE ROLE TPCH_DEVELOPER;
USE WAREHOUSE TPCH_WH;
USE SCHEMA TPCH_ANALYTICS_DB.UDFS;


/* -----------------------------------------------------------------------------
   UDF 1 (SQL): customer tier from total revenue
   Same thresholds as REPORTS.CUSTOMER_LTV, so the rule lives in ONE place.
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE FUNCTION UDF_CUSTOMER_TIER(TOTAL_REVENUE NUMBER(15,2))
RETURNS VARCHAR
LANGUAGE SQL
IMMUTABLE
COMMENT = 'VIP >= 500k, GOLD >= 200k, SILVER >= 100k, BRONZE >= 50k, else STANDARD'
AS
$$
    CASE
        WHEN TOTAL_REVENUE IS NULL     THEN 'STANDARD'
        WHEN TOTAL_REVENUE >= 500000   THEN 'VIP'
        WHEN TOTAL_REVENUE >= 200000   THEN 'GOLD'
        WHEN TOTAL_REVENUE >= 100000   THEN 'SILVER'
        WHEN TOTAL_REVENUE >=  50000   THEN 'BRONZE'
        ELSE 'STANDARD'
    END
$$;


/* -----------------------------------------------------------------------------
   UDF 2 (SQL): validate phone number
   TPC-H phone format: CC-LLL-LLL-NNNN  (e.g. 25-989-741-2988)
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE FUNCTION UDF_IS_VALID_PHONE(PHONE VARCHAR)
RETURNS BOOLEAN
LANGUAGE SQL
IMMUTABLE
COMMENT = 'TRUE if phone matches NN-NNN-NNN-NNNN'
AS
$$
    COALESCE(REGEXP_LIKE(TRIM(PHONE), '^[0-9]{2}-[0-9]{3}-[0-9]{3}-[0-9]{4}$'), FALSE)
$$;

-- UDF 2b (SQL): domain rule – in TPC-H the country code = nation key + 10
CREATE OR REPLACE FUNCTION UDF_PHONE_MATCHES_NATION(PHONE VARCHAR, NATIONKEY NUMBER)
RETURNS BOOLEAN
LANGUAGE SQL
IMMUTABLE
COMMENT = 'TRUE if the phone country code equals NATIONKEY + 10 (TPC-H rule)'
AS
$$
    COALESCE(TRY_TO_NUMBER(SPLIT_PART(TRIM(PHONE), '-', 1)) = NATIONKEY + 10, FALSE)
$$;


/* -----------------------------------------------------------------------------
   UDF 3 (SQL): validate email
   (TPC-H has no email column – tested with sample values below)
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE FUNCTION UDF_IS_VALID_EMAIL(EMAIL VARCHAR)
RETURNS BOOLEAN
LANGUAGE SQL
IMMUTABLE
COMMENT = 'Basic RFC-like email check: local@domain.tld'
AS
$$
    COALESCE(
        REGEXP_LIKE(TRIM(EMAIL), '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)*[.][A-Za-z]{2,}$')
        AND NOT CONTAINS(EMAIL, '..'),
        FALSE)
$$;


/* -----------------------------------------------------------------------------
   UDF 3b (Python): the same email check written in Python
   Shows a Python UDF running inside Snowflake (no external packages needed).
   ----------------------------------------------------------------------------- */
CREATE OR REPLACE FUNCTION UDF_IS_VALID_EMAIL_PY(EMAIL VARCHAR)
RETURNS BOOLEAN
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
HANDLER = 'is_valid_email'
COMMENT = 'Python version of UDF_IS_VALID_EMAIL'
AS
$$
import re

_PATTERN = re.compile(r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$")

def is_valid_email(email):
    if email is None:
        return False
    email = email.strip()
    if len(email) > 254 or ".." in email:
        return False
    return _PATTERN.match(email) is not None
$$;

SHOW USER FUNCTIONS IN SCHEMA TPCH_ANALYTICS_DB.UDFS;


/* =============================================================================
   TESTS (screenshot the results)
   ============================================================================= */

-- Test 1a: tier boundaries
SELECT v.REVENUE, UDF_CUSTOMER_TIER(v.REVENUE) AS TIER
FROM VALUES (NULL), (0), (49999.99), (50000), (100000), (199999.99), (200000), (500000), (1250000) AS v(REVENUE);

-- Test 1b: UDF agrees with the tier stored in the Gold layer (expected 0 mismatches)
SELECT COUNT(*) AS TOTAL_CUSTOMERS,
       SUM(IFF(UDF_CUSTOMER_TIER(TOTAL_SPENT) <> CUSTOMER_TIER, 1, 0)) AS MISMATCHES
FROM TPCH_ANALYTICS_DB.REPORTS.CUSTOMER_LTV;

-- Test 1c: business use – revenue per tier and region
SELECT C_REGION_NAME, UDF_CUSTOMER_TIER(TOTAL_SPENT) AS TIER,
       COUNT(*) AS CUSTOMERS, ROUND(SUM(TOTAL_SPENT) / 1e6, 2) AS SPENT_MILLION
FROM TPCH_ANALYTICS_DB.REPORTS.CUSTOMER_LTV
GROUP BY 1, 2
ORDER BY 1, SPENT_MILLION DESC;

-- Test 2a: phone validation on sample values
SELECT v.PHONE, UDF_IS_VALID_PHONE(v.PHONE) AS IS_VALID
FROM VALUES ('25-989-741-2988'), ('  13-750-942-6364 '), ('25-989-741-298'),
            ('+358 40 123 4567'), ('25/989/741/2988'), (NULL) AS v(PHONE);

-- Test 2b: phone validation on real data (customers + suppliers)
SELECT 'CUSTOMER' AS SOURCE, COUNT(*) AS TOTAL,
       SUM(IFF(UDF_IS_VALID_PHONE(C_PHONE), 1, 0))                      AS VALID_FORMAT,
       SUM(IFF(UDF_PHONE_MATCHES_NATION(C_PHONE, C_NATIONKEY), 1, 0))   AS MATCHES_NATION
FROM TPCH_ANALYTICS_DB.ANALYTICS.CUSTOMER_SILVER
UNION ALL
SELECT 'SUPPLIER', COUNT(*),
       SUM(IFF(UDF_IS_VALID_PHONE(S_PHONE), 1, 0)),
       SUM(IFF(UDF_PHONE_MATCHES_NATION(S_PHONE, S_NATIONKEY), 1, 0))
FROM TPCH_ANALYTICS_DB.STAGING.SUPPLIER;

-- Test 3: email validation – SQL vs Python must agree
SELECT v.EMAIL,
       UDF_IS_VALID_EMAIL(v.EMAIL)    AS SQL_RESULT,
       UDF_IS_VALID_EMAIL_PY(v.EMAIL) AS PY_RESULT,
       SQL_RESULT = PY_RESULT         AS SAME
FROM VALUES ('an.nguyen@example.com'), ('first.last+tpch@uni.vaasa.fi'), ('user@sub.domain.co.uk'),
            ('no-at-sign.com'), ('two@@example.com'), ('double..dot@example.com'),
            ('missing-tld@example'), ('space in@example.com'), (''), (NULL) AS v(EMAIL);

-- Test 4: the ANALYST role can use the functions (via future grant)
USE ROLE TPCH_ANALYST;
SELECT TPCH_ANALYTICS_DB.UDFS.UDF_CUSTOMER_TIER(123456)            AS TIER,
       TPCH_ANALYTICS_DB.UDFS.UDF_IS_VALID_PHONE('25-989-741-2988') AS PHONE_OK;
USE ROLE TPCH_DEVELOPER;
