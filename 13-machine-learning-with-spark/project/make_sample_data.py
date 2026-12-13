"""Create a made-up car fuel-efficiency dataset (MPG) with realistic relationships."""
import numpy as np
import pandas as pd

rng = np.random.default_rng(11)
n = 400
cyl = rng.choice([4, 6, 8], n, p=[0.5, 0.25, 0.25])
disp = cyl * rng.normal(40, 6, n)
hp = disp * rng.normal(0.45, 0.06, n) + 20
weight = 1500 + disp * 5.5 + rng.normal(0, 180, n)
accel = 22 - hp / 20 + rng.normal(0, 1.2, n)
year = rng.integers(70, 83, n)
origin = rng.choice(["American", "European", "Japanese"], n, p=[0.6, 0.18, 0.22])
mpg = 46 - 0.006 * weight - 0.04 * hp + 0.45 * (year - 70) + np.where(origin == "Japanese", 1.5, 0) + rng.normal(0, 2.2, n)
pd.DataFrame({
    "MPG": mpg.round(1), "Cylinders": cyl, "Engine_Disp": disp.round(0), "Horsepower": hp.round(0),
    "Weight": weight.round(0), "Accelerate": accel.round(1), "Year": year, "Origin": origin,
}).to_csv("data/sample/mpg.csv", index=False)
print(n, "rows")
