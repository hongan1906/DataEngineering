# Spark ML Pipeline: Predicting Car Fuel Efficiency (MPG)

Final project for *Machine Learning with Apache Spark*, IBM / Coursera.

> **Note:** I rebuilt this code after finishing the course, because the lab notebook wasn't saved. The course graded the project through a quiz on its results (100%). This script covers the same steps and is tested. The data in `data/sample` is **made up**, generated with realistic relationships (heavier, more powerful cars use more fuel; newer cars use less).

## Pipeline ([`mpg_pipeline.py`](mpg_pipeline.py))
```
CSV ─► clean (drop duplicates, nulls) ─► Parquet
     └► StringIndexer(Origin) ─► OneHotEncoder ─► VectorAssembler ─► StandardScaler ─► LinearRegression
                                         Pipeline.fit(train 70%) ─► evaluate on test 30% ─► save / load model
```

| Stage | Type | Purpose |
|---|---|---|
| `StringIndexer` | estimator | Origin text → index |
| `OneHotEncoder` | estimator | index → one-hot vector (no fake ordering between countries) |
| `VectorAssembler` | transformer | numeric columns + origin vector → one `raw_features` vector |
| `StandardScaler` | estimator | scale features so coefficients are comparable |
| `LinearRegression` | estimator | predict MPG |

## Results on the sample data
| Metric (test set) | Value |
|---|---|
| RMSE | 2.54 MPG |
| MAE | 1.93 MPG |
| R² | 0.79 |

The reloaded model gives identical metrics, which shows the saved pipeline includes all the preprocessing. The largest negative scaled coefficients are weight and horsepower; model year is positive.

## Run
```bash
pip install -r requirements.txt          # needs Java 8/11/17
python make_sample_data.py               # writes data/sample/mpg.csv
python mpg_pipeline.py
pytest -q                                # model quality check + cleaning test
```

## What I learned
- Putting the preprocessing inside the `Pipeline` means training and prediction always get exactly the same transformations, so nothing leaks from the test set.
- Use one-hot encoding for categories: a plain index would tell the model "Japanese > European".
- RMSE is in MPG units, so it's easy to explain; R² tells how much of the variation the model explains.
