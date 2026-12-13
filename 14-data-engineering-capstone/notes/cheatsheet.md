# Course 14 — Capstone command reference

One place for the commands used across the six modules. Full scripts are in `../project/`.

## Module 1 — MySQL OLTP
```sql
CREATE TABLE sales_data (product_id INT, customer_id INT, price INT, quantity INT, timestamp DATETIME);
LOAD DATA LOCAL INFILE '/data/oltpdata.csv' INTO TABLE sales_data FIELDS TERMINATED BY ',' (product_id, customer_id, price, quantity, timestamp);
SELECT COUNT(*) FROM sales_data;                 -- 2605
CREATE INDEX ts ON sales_data (timestamp);
SHOW INDEX FROM sales_data;
```
```bash
mysqldump -u root -p --no-tablespaces sales sales_data > sales_data.sql
```

## Module 2 — MongoDB catalog
```bash
mongoimport -u root -p "$MONGO_PASSWORD" --authenticationDatabase admin --db catalog --collection electronics --file catalog.json
mongoexport -u root -p "$MONGO_PASSWORD" --authenticationDatabase admin --db catalog --collection electronics --type=csv --fields _id,type,model --out electronics.csv
```
```javascript
db.electronics.createIndex({ type: 1 })
db.electronics.countDocuments({ type: "laptop" })
db.electronics.countDocuments({ type: "smart phone", "screen size": 6 })
db.electronics.aggregate([{ $match: { type: "smart phone" } },
                          { $group: { _id: "$type", avg: { $avg: "$screen size" } } }])
```

## Module 3 — PostgreSQL warehouse reporting
```sql
GROUP BY GROUPING SETS (country, category)
GROUP BY ROLLUP (year, country)
GROUP BY CUBE (year, country)
CREATE MATERIALIZED VIEW total_sales_per_country AS
  SELECT country, SUM(amount) AS total_sales FROM FactSales f JOIN DimCountry c USING (countryid) GROUP BY country;
REFRESH MATERIALIZED VIEW total_sales_per_country;
```

## Module 5 — incremental ETL pattern
```python
last = pg.execute("SELECT COALESCE(MAX(rowid), 0) FROM sales_data").fetchone()[0]
rows = mysql.execute("SELECT rowid, product_id, customer_id, quantity FROM sales_data WHERE rowid > %s", (last,))
execute_values(pg_cur, "INSERT INTO sales_data (rowid, product_id, customer_id, quantity) VALUES %s", rows)
pg_conn.commit()
```

## Module 5 — Airflow web-log DAG
```bash
cut -d' ' -f1 accesslog.txt > extracted_data.txt          # extract IPs
grep -vxF '198.46.149.143' extracted_data.txt > transformed_data.txt   # filter
tar -cvf weblog.tar transformed_data.txt                  # load/archive
airflow dags unpause process_web_log && airflow dags trigger process_web_log
```

## Module 6 — Spark
```python
df = spark.read.csv("searchterms.csv", header=True, inferSchema=True)
df.count(); len(df.columns); df.show(5)
df.filter(F.col("searchterm") == "gaming laptop").count()
df.groupBy("searchterm").count().orderBy(F.desc("count")).show(5)
model = LinearRegressionModel.load("sales_prediction.model")
```

## Local platform
```bash
cp .env.example .env && make data && make up && make airflow
```
