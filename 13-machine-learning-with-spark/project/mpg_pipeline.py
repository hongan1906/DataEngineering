"""Spark ML pipeline: predict car fuel efficiency (MPG).

ETL      - read CSV, drop duplicates and nulls, save clean data as Parquet
Features - StringIndexer + OneHotEncoder (Origin), VectorAssembler, StandardScaler
Model    - LinearRegression in a Pipeline, 70/30 train/test split
Evaluate - RMSE, MAE, R² on the test set
Persist  - save the fitted PipelineModel, load it back, predict again

Usage:  python mpg_pipeline.py --data data/sample/mpg.csv
"""
import argparse

from pyspark.ml import Pipeline, PipelineModel
from pyspark.ml.evaluation import RegressionEvaluator
from pyspark.ml.feature import OneHotEncoder, StandardScaler, StringIndexer, VectorAssembler
from pyspark.ml.regression import LinearRegression
from pyspark.sql import SparkSession

NUMERIC = ["Cylinders", "Engine_Disp", "Horsepower", "Weight", "Accelerate", "Year"]
LABEL = "MPG"


def clean(df):
    return df.dropDuplicates().dropna()


def build_pipeline():
    indexer = StringIndexer(inputCol="Origin", outputCol="OriginIdx", handleInvalid="keep")
    encoder = OneHotEncoder(inputCols=["OriginIdx"], outputCols=["OriginVec"])
    assembler = VectorAssembler(inputCols=NUMERIC + ["OriginVec"], outputCol="raw_features")
    scaler = StandardScaler(inputCol="raw_features", outputCol="features", withMean=True)
    lr = LinearRegression(featuresCol="features", labelCol=LABEL)
    return Pipeline(stages=[indexer, encoder, assembler, scaler, lr])


def evaluate(predictions):
    ev = RegressionEvaluator(labelCol=LABEL, predictionCol="prediction")
    return {m: round(ev.evaluate(predictions, {ev.metricName: m}), 3) for m in ("rmse", "mae", "r2")}


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", default="data/sample/mpg.csv")
    p.add_argument("--model-dir", default="output/mpg_model")
    a = p.parse_args()

    spark = SparkSession.builder.appName("MPG regression").master("local[*]").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")

    # ETL
    raw = spark.read.csv(a.data, header=True, inferSchema=True)
    df = clean(raw)
    print(f"rows: raw={raw.count()} clean={df.count()}")
    df.write.mode("overwrite").parquet("output/mpg_clean.parquet")

    # Train / evaluate
    train, test = df.randomSplit([0.7, 0.3], seed=42)
    model = build_pipeline().fit(train)
    preds = model.transform(test)
    preds.select(LABEL, "prediction").show(5)
    print("test metrics:", evaluate(preds))

    lr_model = model.stages[-1]
    print("intercept:", round(lr_model.intercept, 3))
    print("coefficients (scaled features):", [round(float(c), 3) for c in lr_model.coefficients])

    # Persist and reload
    model.write().overwrite().save(a.model_dir)
    reloaded = PipelineModel.load(a.model_dir)
    print("reloaded model metrics:", evaluate(reloaded.transform(test)))

    spark.stop()


if __name__ == "__main__":
    main()
