# Course 13 — Spark ML cheat sheet

## Setup and data
```python
import findspark; findspark.init()          # in lab notebooks
from pyspark.sql import SparkSession, functions as F
spark = SparkSession.builder.appName("ml").getOrCreate()

df = spark.read.csv("mpg.csv", header=True, inferSchema=True)
df = df.dropna().dropDuplicates()
df.describe().show()
train, test = df.randomSplit([0.7, 0.3], seed=42)
```

## Regression pipeline
```python
from pyspark.ml import Pipeline
from pyspark.ml.feature import VectorAssembler, StandardScaler, StringIndexer, OneHotEncoder
from pyspark.ml.regression import LinearRegression

indexer = StringIndexer(inputCol="Origin", outputCol="OriginIdx")
encoder = OneHotEncoder(inputCols=["OriginIdx"], outputCols=["OriginVec"])
assembler = VectorAssembler(inputCols=["Cylinders", "Engine Disp", "Horsepower", "Weight", "OriginVec"],
                            outputCol="raw_features")
scaler = StandardScaler(inputCol="raw_features", outputCol="features")
lr = LinearRegression(featuresCol="features", labelCol="MPG")

pipeline = Pipeline(stages=[indexer, encoder, assembler, scaler, lr])
model = pipeline.fit(train)
pred = model.transform(test)
pred.select("MPG", "prediction").show(5)
```

## Evaluate
```python
from pyspark.ml.evaluation import RegressionEvaluator, MulticlassClassificationEvaluator, ClusteringEvaluator

ev = RegressionEvaluator(labelCol="MPG", predictionCol="prediction")
print("RMSE", ev.evaluate(pred, {ev.metricName: "rmse"}))
print("R2  ", ev.evaluate(pred, {ev.metricName: "r2"}))
print("MAE ", ev.evaluate(pred, {ev.metricName: "mae"}))

lr_model = model.stages[-1]
lr_model.coefficients, lr_model.intercept
```

## Classification
```python
from pyspark.ml.classification import LogisticRegression, RandomForestClassifier
label = StringIndexer(inputCol="Class", outputCol="label")
clf = LogisticRegression(featuresCol="features", labelCol="label")
m = Pipeline(stages=[label, assembler, scaler, clf]).fit(train)
p = m.transform(test)
acc = MulticlassClassificationEvaluator(labelCol="label", metricName="accuracy").evaluate(p)
```

## Clustering
```python
from pyspark.ml.clustering import KMeans
km = KMeans(k=3, seed=1, featuresCol="features")
km_model = km.fit(assembled_df)
clusters = km_model.transform(assembled_df)
ClusteringEvaluator().evaluate(clusters)     # silhouette
clusters.groupBy("prediction").count().show()
```

## Tuning
```python
from pyspark.ml.tuning import ParamGridBuilder, CrossValidator
grid = (ParamGridBuilder()
        .addGrid(lr.regParam, [0.0, 0.1, 0.5])
        .addGrid(lr.elasticNetParam, [0.0, 0.5, 1.0])
        .build())
cv = CrossValidator(estimator=pipeline, estimatorParamMaps=grid,
                    evaluator=RegressionEvaluator(labelCol="MPG", metricName="rmse"), numFolds=3)
best = cv.fit(train).bestModel
```

## Save / load
```python
model.write().overwrite().save("models/mpg_pipeline")
from pyspark.ml import PipelineModel
loaded = PipelineModel.load("models/mpg_pipeline")

# single model (capstone): predict one year
from pyspark.ml.regression import LinearRegressionModel
m = LinearRegressionModel.load("sales_prediction.model")
one = VectorAssembler(inputCols=["year"], outputCol="features").transform(
    spark.createDataFrame([(2023, 0)], ["year", "sales"]))
m.transform(one).select("prediction").show()
```
