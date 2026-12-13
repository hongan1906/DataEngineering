# Course 13 — Machine Learning with Apache Spark: theory review

## 1. Machine learning basics
- **Supervised learning**: learn from labelled data.
  - **Regression** → predict a number (sales, price, fuel use).
  - **Classification** → predict a category (spam/not spam, beans type).
- **Unsupervised learning**: no labels — **clustering** (customer segments), dimensionality reduction.
- Workflow: define problem → get data → clean/explore → feature engineering → split train/test → train → evaluate → tune → deploy → monitor.

## 2. Why Spark for ML
- Data too large for one machine; Spark distributes data preparation and training.
- **Spark MLlib** (`pyspark.ml`): DataFrame-based API with feature tools, algorithms, pipelines, evaluation and tuning.

## 3. Key concepts in `pyspark.ml`
- **Transformer**: takes a DataFrame, returns a new one (`transform()`), e.g. `VectorAssembler`, a fitted model.
- **Estimator**: learns from data (`fit()`) and returns a Transformer/model, e.g. `LinearRegression`, `StringIndexer`.
- **Pipeline**: chain of stages (transformers + estimators) → fit once, apply the same steps to new data (no leakage, reproducible).
- Models need a single **`features` vector column** and a **`label`** column.

## 4. Feature engineering
| Tool | What it does |
|---|---|
| `VectorAssembler` | Combine numeric columns into one vector |
| `StringIndexer` | Category text → numeric index |
| `OneHotEncoder` | Index → one-hot vector |
| `StandardScaler` / `MinMaxScaler` | Scale features (important for distance-based algorithms) |
| `Tokenizer`, `HashingTF`, `IDF` | Text features |

## 5. Algorithms in the course
| Task | Algorithms |
|---|---|
| Regression | Linear regression, decision tree / random forest regressors |
| Classification | Logistic regression, decision tree, random forest |
| Clustering | K-means |

## 6. Evaluation
- Always evaluate on data not used for training: `randomSplit([0.7, 0.3], seed=42)`.
- **Regression metrics**: RMSE (error in label units, penalises large errors), MAE, **R²** (share of variance explained).
- **Classification metrics**: accuracy, precision, recall, F1, ROC AUC; confusion matrix.
- **Clustering**: silhouette score; choose k with the elbow method.
- **Overfitting** = great on train, poor on test → simplify, regularise, more data, cross-validation.

## 7. Tuning
- **Hyperparameters** (set before training: tree depth, regularisation) vs parameters (learned).
- `ParamGridBuilder` + `CrossValidator` (k-fold) or `TrainValidationSplit`.

## 8. Saving and serving models
- `model.save(path)` / `PipelineModel.load(path)`; also `LinearRegressionModel.load()` as in the capstone.
- Saved pipelines include preprocessing, so new data gets identical treatment.

## 9. Spark Structured Streaming + ML (intro)
- Apply a saved model to a streaming DataFrame for near real-time predictions.

## Course project
**Spark ML application**: ETL on a dataset (e.g. car mileage / MPG data) → clean and assemble features → train a regression model in a pipeline → evaluate with RMSE/R² → save and load the model.

## Interview questions
1. **Transformer vs estimator?** `transform()` vs `fit()` that returns a model.
2. **Why use a Pipeline?** Same preprocessing at train and predict time, no leakage, one object to save.
3. **RMSE vs R²?** Error size in units vs proportion of variance explained.
4. **How do you detect overfitting?** Compare train vs test metrics; cross-validation.
5. **Why scale features?** Algorithms using distance/gradient are sensitive to feature magnitude.
