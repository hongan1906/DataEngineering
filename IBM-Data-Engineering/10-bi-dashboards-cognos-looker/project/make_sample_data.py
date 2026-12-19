"""Create a made-up car-sales dataset (one row per sale) for the dashboard."""
import numpy as np
import pandas as pd

rng = np.random.default_rng(42)
n = 3000
models = ["Compact", "Sedan", "SUV", "Pickup", "Electric"]
dealers = ["North", "South", "East", "West"]
dates = pd.to_datetime("2025-01-01") + pd.to_timedelta(rng.integers(0, 730, n), unit="D")
model = rng.choice(models, n, p=[0.28, 0.24, 0.26, 0.12, 0.10])
base = {"Compact": 22000, "Sedan": 30000, "SUV": 41000, "Pickup": 47000, "Electric": 52000}
price = np.array([base[m] for m in model]) * rng.normal(1.0, 0.08, n)
# electric sales grow over time
keep = (model != "Electric") | (rng.random(n) < (dates.dayofyear / 365 + (dates.year - 2025)) / 2)
df = pd.DataFrame({
    "sale_date": dates.date, "model": model, "dealer_region": rng.choice(dealers, n),
    "price_eur": price.round(0).astype(int),
    "customer_rating": np.clip(rng.normal(4.1, 0.6, n), 1, 5).round(1),
})[keep]
df.sort_values("sale_date").to_csv("data/sample/car_sales.csv", index=False)
print(len(df), "rows")
