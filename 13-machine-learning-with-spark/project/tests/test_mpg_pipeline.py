import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
pytest.importorskip("pyspark")
from pyspark.sql import SparkSession  # noqa: E402
import mpg_pipeline as mp  # noqa: E402


@pytest.fixture(scope="module")
def spark():
    s = SparkSession.builder.master("local[1]").appName("test").getOrCreate()
    yield s
    s.stop()


def test_pipeline_learns(spark):
    df = mp.clean(spark.read.csv(str(ROOT / "data/sample/mpg.csv"), header=True, inferSchema=True))
    train, test = df.randomSplit([0.7, 0.3], seed=42)
    metrics = mp.evaluate(mp.build_pipeline().fit(train).transform(test))
    assert metrics["r2"] > 0.7          # the sample data has a strong linear signal
    assert metrics["rmse"] < 4


def test_clean_drops_nulls_and_duplicates(spark):
    df = spark.createDataFrame([(1.0, "a"), (1.0, "a"), (None, "b")], ["MPG", "Origin"])
    assert mp.clean(df).count() == 1
