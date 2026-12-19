import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
pyspark = pytest.importorskip("pyspark")
from pyspark.sql import SparkSession  # noqa: E402
import spark_employees as se  # noqa: E402


@pytest.fixture(scope="module")
def spark():
    s = SparkSession.builder.master("local[1]").appName("test").getOrCreate()
    yield s
    s.stop()


def test_schema_and_count(spark):
    df = se.build(spark, str(ROOT / "data/sample/employees.csv"))
    assert df.count() == 60
    assert dict(df.dtypes)["Salary"] == "int"


def test_avg_salary_matches_pandas(spark):
    import pandas as pd
    df = se.build(spark, str(ROOT / "data/sample/employees.csv"))
    got = {r.Department: r.avg_salary for r in se.avg_salary_by_department(df).collect()}
    exp = pd.read_csv(ROOT / "data/sample/employees.csv").groupby("Department").Salary.mean().round(2).to_dict()
    assert got == pytest.approx(exp)


def test_bonus(spark):
    df = spark.createDataFrame([(1, "x", 1000, 30, 1)], se.SCHEMA)
    assert se.with_bonus(df).first().SalaryAfterBonus == 1100.0
