# Spark DataFrames and Spark SQL: Employee Analysis

Final assignment for *Introduction to Big Data with Spark and Hadoop*, IBM / Coursera.

> **Note:** I rebuilt this code after finishing the course, because the lab notebook wasn't saved. The course graded the assignment through a final assessment quiz (90%). This script does the same kind of DataFrame and Spark SQL tasks and is tested. The data in `data/sample` is **made up**.

## What the script does ([`spark_employees.py`](spark_employees.py))
| # | Task | Spark feature |
|---|---|---|
| 1–2 | Load the CSV with an explicit schema, print schema and first rows | `StructType`, `read.csv(schema=...)` |
| 3 | Register a temporary view | `createOrReplaceTempView` |
| 4 | Employees older than 30 | Spark SQL `WHERE` |
| 5 | Average salary and headcount per department | `groupBy().agg()` |
| 6 | Names starting with "A" | `filter(col.startswith)` |
| 7 | Salary after a 10 % bonus | `withColumn` |
| 8 | Max salary per age | Spark SQL `GROUP BY` |
| 9 | Pairs of colleagues in the same department | self-join with aliases |
| 10 | Average age of employees earning over 5,000 | Spark SQL aggregate |
| 11 | Total salary per department, highest first | `orderBy(desc)` |
| 12 | Save as Parquet and read back | `write.parquet` |

## Run
```bash
pip install -r requirements.txt          # needs Java 8/11/17
python spark_employees.py --data data/sample/employees.csv
pytest -q                                # 3 tests: schema, averages vs pandas, bonus maths
```
If you see `PYTHON_VERSION_MISMATCH`, set `PYSPARK_PYTHON` and `PYSPARK_DRIVER_PYTHON` to the same Python interpreter.

## What I learned
- An explicit schema is faster than `inferSchema` (no extra pass over the data) and catches bad types early.
- Transformations are lazy: nothing runs until `show()`, `count()` or `write`.
- The same question can be answered with SQL or the DataFrame API. Both compile to the same optimized plan.
