# Course 9 — Data warehouse SQL cheat sheet (PostgreSQL / Db2)

## Star schema DDL
```sql
CREATE TABLE DimDate (
    dateid INT PRIMARY KEY,           -- e.g. 20261213
    date DATE NOT NULL, year INT, quarter INT, quartername VARCHAR(2),
    month INT, monthname VARCHAR(10), day INT, weekday INT, weekdayname VARCHAR(10)
);
CREATE TABLE DimStation (stationid INT PRIMARY KEY, city VARCHAR(50) NOT NULL);
CREATE TABLE DimTruck   (truckid   INT PRIMARY KEY, trucktype VARCHAR(20) NOT NULL);

CREATE TABLE FactTrips (
    tripid INT PRIMARY KEY,
    dateid INT NOT NULL REFERENCES DimDate(dateid),
    stationid INT NOT NULL REFERENCES DimStation(stationid),
    truckid INT NOT NULL REFERENCES DimTruck(truckid),
    wastecollected DECIMAL(10,2) NOT NULL
);
```

## Load (dimensions first)
```sql
\copy DimDate    FROM 'DimDate.csv'    WITH (FORMAT csv, HEADER true)
\copy DimStation FROM 'DimStation.csv' WITH (FORMAT csv, HEADER true)
\copy DimTruck   FROM 'DimTruck.csv'   WITH (FORMAT csv, HEADER true)
\copy FactTrips  FROM 'FactTrips.csv'  WITH (FORMAT csv, HEADER true)
```

## Verify the load
```sql
SELECT COUNT(*) FROM FactTrips;
SELECT COUNT(*) FROM FactTrips f LEFT JOIN DimStation s USING (stationid) WHERE s.stationid IS NULL;  -- orphans = 0
SELECT SUM(wastecollected) FROM FactTrips;   -- compare to source total
```

## Typical star query
```sql
SELECT d.year, s.city, SUM(f.wastecollected) AS total
FROM FactTrips f
JOIN DimDate d    ON f.dateid = d.dateid
JOIN DimStation s ON f.stationid = s.stationid
WHERE d.year = 2019
GROUP BY d.year, s.city
ORDER BY total DESC;
```

## GROUPING SETS / ROLLUP / CUBE
```sql
-- only the listed groupings
GROUP BY GROUPING SETS ((f.stationid), (t.trucktype))

-- hierarchy with subtotals and grand total: (y,c,s), (y,c), (y), ()
GROUP BY ROLLUP (d.year, s.city, f.stationid)

-- every combination: 2^3 = 8 groupings
GROUP BY CUBE (d.year, s.city, f.stationid)

-- tell subtotal rows apart
SELECT d.year, s.city, GROUPING(s.city) AS is_city_subtotal, SUM(...)
...
GROUP BY ROLLUP (d.year, s.city);
SELECT COALESCE(s.city, 'ALL CITIES') ...
```

## Materialized views
```sql
-- PostgreSQL
CREATE MATERIALIZED VIEW max_waste_stats AS
SELECT s.city, f.stationid, t.trucktype, MAX(f.wastecollected) AS max_waste
FROM FactTrips f JOIN DimStation s USING (stationid) JOIN DimTruck t USING (truckid)
GROUP BY s.city, f.stationid, t.trucktype;
REFRESH MATERIALIZED VIEW max_waste_stats;

-- Db2: materialized query table (MQT)
CREATE TABLE max_waste_stats AS (SELECT ...) DATA INITIALLY DEFERRED REFRESH DEFERRED;
REFRESH TABLE max_waste_stats;
```

## SCD Type 2 pattern
```sql
CREATE TABLE DimSupplier (
    supplier_key SERIAL PRIMARY KEY,     -- surrogate key per version
    supplier_id  INT,                    -- natural key from source
    name VARCHAR(100), country VARCHAR(2),
    valid_from DATE, valid_to DATE DEFAULT '9999-12-31', is_current BOOLEAN DEFAULT TRUE
);
-- on change: close the old row, insert the new one
UPDATE DimSupplier SET valid_to = CURRENT_DATE, is_current = FALSE WHERE supplier_id = 7 AND is_current;
INSERT INTO DimSupplier (supplier_id, name, country, valid_from) VALUES (7, 'Acme', 'SE', CURRENT_DATE);
```

## Date dimension generator (PostgreSQL)
```sql
INSERT INTO DimDate
SELECT TO_CHAR(d, 'YYYYMMDD')::INT, d, EXTRACT(YEAR FROM d), EXTRACT(QUARTER FROM d),
       'Q' || EXTRACT(QUARTER FROM d), EXTRACT(MONTH FROM d), TO_CHAR(d, 'Month'),
       EXTRACT(DAY FROM d), EXTRACT(ISODOW FROM d), TO_CHAR(d, 'Day')
FROM generate_series('2024-01-01'::DATE, '2026-12-31', '1 day') AS d;
```
