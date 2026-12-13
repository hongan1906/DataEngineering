# Course 2 — Python cheat sheet

## Strings
```python
s = "Supply Chain"
s[0], s[-1], s[0:6]          # 'S', 'n', 'Supply'
s.upper(); s.lower(); s.replace("Chain", "Data")
s.split(" ")                  # ['Supply', 'Chain']
f"{name} has {n:,} rows"      # f-string, thousands separator
```

## Lists, tuples, sets, dicts
```python
lst = [3, 1, 2]; lst.append(4); lst.extend([5, 6]); lst.sort(); lst.pop()
squares = [x**2 for x in range(5) if x % 2 == 0]   # list comprehension
t = (1, "a")
s = {1, 2, 2}                 # {1, 2}; s.add(3); a | b, a & b, a - b
d = {"sku": "A1", "qty": 5}
d["qty"]; d.get("price", 0); d.keys(); d.values(); d.items()
{k: v for k, v in d.items() if v}                  # dict comprehension
```

## Control flow and functions
```python
for i, item in enumerate(items): ...
for a, b in zip(list1, list2): ...
while x < 10: x += 1

def total(qty, price=1.0, *args, **kwargs):
    return qty * price

sorted(rows, key=lambda r: r["qty"], reverse=True)
list(map(str.upper, names)); list(filter(lambda x: x > 0, nums))
```

## Exceptions
```python
try:
    value = int(text)
except ValueError as e:
    print("bad input:", e)
else:
    print("ok")
finally:
    print("always runs")
```

## Classes
```python
class Supplier:
    def __init__(self, name, rating=0):
        self.name = name
        self.rating = rating
    def upgrade(self):
        self.rating += 1

s = Supplier("Acme"); s.upgrade()
```

## Files
```python
with open("data.txt") as f:            # read
    lines = f.readlines()
with open("out.txt", "w") as f:        # write (overwrite)
    f.write("hello\n")
```

## NumPy
```python
import numpy as np
a = np.array([1, 2, 3]); a * 2; a.mean(); a.std(); a.shape
np.dot(a, a); np.linspace(0, 1, 5); np.arange(0, 10, 2)
```

## pandas
```python
import pandas as pd
df = pd.read_csv("file.csv")           # read_json, read_excel, read_xml
df.head(); df.info(); df.describe(); df.shape; df.dtypes
df["col"]; df[["a", "b"]]
df.loc[df["qty"] > 10, ["sku", "qty"]]  # label-based filter
df.iloc[0:5, 0:2]                       # position-based
df.isna().sum(); df.dropna(); df.fillna(0)
df.groupby("country")["sales"].sum()
df.sort_values("sales", ascending=False)
pd.merge(a, b, on="id", how="left")
df["total"] = df["qty"] * df["price"]
df.to_csv("out.csv", index=False)
```

## APIs and scraping
```python
import requests
r = requests.get("https://api.example.com/items", params={"limit": 10}, timeout=10)
r.status_code; r.raise_for_status(); data = r.json()

from bs4 import BeautifulSoup
soup = BeautifulSoup(requests.get(url).text, "html.parser")
rows = soup.find("table").find_all("tr")
tables = pd.read_html(url)              # all HTML tables as DataFrames
```
