# Course 12 — Hadoop, Hive and PySpark cheat sheet

## HDFS commands
```bash
hdfs dfs -ls /
hdfs dfs -mkdir -p /user/an/data
hdfs dfs -put local.csv /user/an/data/        # upload
hdfs dfs -get /user/an/data/out.csv .         # download
hdfs dfs -cat /user/an/data/out.csv | head
hdfs dfs -rm -r /user/an/tmp
hdfs dfsadmin -report                          # cluster health
```

## MapReduce word count (run the example jar)
```bash
hadoop jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar \
  wordcount /user/an/input /user/an/output
hdfs dfs -cat /user/an/output/part-r-00000
```

## Hive
```sql
CREATE TABLE employee (emp_id STRING, name STRING, salary INT)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ',';
LOAD DATA LOCAL INPATH '/data/emp.csv' INTO TABLE employee;
SELECT name, salary FROM employee WHERE salary > 50000;
```

## PySpark session
```python
from pyspark.sql import SparkSession, functions as F
spark = SparkSession.builder.appName("lab").master("local[*]").getOrCreate()
sc = spark.sparkContext
```

## RDDs
```python
rdd = sc.parallelize(range(10), 4)
rdd.map(lambda x: x * 2).filter(lambda x: x > 5).collect()
rdd.reduce(lambda a, b: a + b)
words = sc.textFile("book.txt").flatMap(lambda l: l.split())
counts = words.map(lambda w: (w, 1)).reduceByKey(lambda a, b: a + b)
counts.takeOrdered(5, key=lambda kv: -kv[1])
```

## DataFrames
```python
df = spark.read.csv("emp.csv", header=True, inferSchema=True)
df.printSchema(); df.show(5); df.count(); df.columns
df.select("name", "salary").filter(F.col("salary") > 50000).orderBy(F.desc("salary")).show()
df.withColumn("salary_eur", F.round(F.col("salary") * 0.92, 2))
df.withColumnRenamed("emp_id", "id")
df.groupBy("dept").agg(F.avg("salary").alias("avg_salary"), F.count("*").alias("n")).show()
df.join(dept_df, on="dept_id", how="left")
df.dropna(); df.fillna({"salary": 0}); df.dropDuplicates(["id"])
df.cache()

df.write.mode("overwrite").parquet("out/emp.parquet")
spark.read.parquet("out/emp.parquet")
df.toPandas()        # only for small results!
```

## Spark SQL
```python
df.createOrReplaceTempView("employees")
spark.sql("""
  SELECT dept, AVG(salary) AS avg_salary
  FROM employees GROUP BY dept HAVING AVG(salary) > 50000
""").show()
```

## Explicit schema (faster + safer than inferSchema)
```python
from pyspark.sql.types import StructType, StructField, StringType, IntegerType
schema = StructType([
    StructField("emp_id", StringType(), False),
    StructField("name", StringType(), True),
    StructField("salary", IntegerType(), True),
])
df = spark.read.csv("emp.csv", header=True, schema=schema)
```

## spark-submit
```bash
spark-submit --master local[4] --driver-memory 2g my_job.py --input data/
spark-submit --master yarn --num-executors 4 --executor-memory 4g --executor-cores 2 my_job.py
```

## Structured Streaming (shape)
```python
stream = (spark.readStream.format("kafka")
          .option("kafka.bootstrap.servers", "localhost:9092")
          .option("subscribe", "toll").load())
query = (stream.selectExpr("CAST(value AS STRING)")
         .writeStream.format("console").outputMode("append").start())
query.awaitTermination()
```
