"""Spark DataFrames and Spark SQL on an employee dataset.

Covers: explicit schema, reading CSV, select/filter, groupBy/agg, withColumn,
temporary view + SQL, sorting, sum, distinct, and writing Parquet.

Usage:  python spark_employees.py --data data/sample/employees.csv
"""
import argparse

from pyspark.sql import SparkSession, functions as F
from pyspark.sql.types import IntegerType, StringType, StructField, StructType

SCHEMA = StructType([
    StructField("Emp_No", IntegerType(), False),
    StructField("Emp_Name", StringType(), True),
    StructField("Salary", IntegerType(), True),
    StructField("Age", IntegerType(), True),
    StructField("Department", IntegerType(), True),
])


def build(spark, path):
    return spark.read.csv(path, header=True, schema=SCHEMA)


def avg_salary_by_department(df):
    return (df.groupBy("Department")
              .agg(F.round(F.avg("Salary"), 2).alias("avg_salary"), F.count("*").alias("employees"))
              .orderBy("Department"))


def with_bonus(df, rate=0.10):
    return df.withColumn("SalaryAfterBonus", F.round(F.col("Salary") * (1 + rate), 2))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", default="data/sample/employees.csv")
    p.add_argument("--out", default="output/employees_parquet")
    a = p.parse_args()

    spark = SparkSession.builder.appName("Employees").master("local[*]").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")

    # 1-2. Load with a defined schema and inspect it
    df = build(spark, a.data)
    df.printSchema()
    df.show(5)

    # 3. Temporary view for Spark SQL
    df.createOrReplaceTempView("employees")

    # 4. Employees older than 30
    spark.sql("SELECT Emp_Name, Age FROM employees WHERE Age > 30 ORDER BY Age").show(5)

    # 5. Average salary per department (DataFrame API)
    avg_salary_by_department(df).show()

    # 6. Names starting with a given letter
    df.filter(F.col("Emp_Name").startswith("A")).select("Emp_No", "Emp_Name").show()

    # 7. New column with 10 % bonus
    with_bonus(df).select("Emp_Name", "Salary", "SalaryAfterBonus").show(5)

    # 8. Maximum salary per age (SQL)
    spark.sql("SELECT Age, MAX(Salary) AS max_salary FROM employees GROUP BY Age ORDER BY Age").show(5)

    # 9. Self-join: pairs of employees in the same department (first 5)
    a_, b_ = df.alias("a"), df.alias("b")
    (a_.join(b_, (F.col("a.Department") == F.col("b.Department")) & (F.col("a.Emp_No") < F.col("b.Emp_No")))
        .select(F.col("a.Emp_Name").alias("employee_1"), F.col("b.Emp_Name").alias("employee_2"), F.col("a.Department"))
        .show(5))

    # 10. Average age of employees earning more than 5,000
    spark.sql("SELECT ROUND(AVG(Age), 1) AS avg_age FROM employees WHERE Salary > 5000").show()

    # 11. Total salary per department, highest first
    df.groupBy("Department").agg(F.sum("Salary").alias("total_salary")).orderBy(F.desc("total_salary")).show()

    # 12. Write the result as Parquet (columnar, compressed)
    with_bonus(df).write.mode("overwrite").parquet(a.out)
    print("Parquet rows:", spark.read.parquet(a.out).count())

    spark.stop()


if __name__ == "__main__":
    main()
