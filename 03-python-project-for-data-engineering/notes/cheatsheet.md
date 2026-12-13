# Course 3 — Python ETL cheat sheet

## Skeleton of the ETL script
```python
import glob
from datetime import datetime
import xml.etree.ElementTree as ET
import pandas as pd

LOG_FILE = "log_file.txt"
TARGET = "transformed_data.csv"

def extract_from_csv(path):  return pd.read_csv(path)
def extract_from_json(path): return pd.read_json(path, lines=True)
def extract_from_xml(path):
    rows = []
    for person in ET.parse(path).getroot():
        rows.append({
            "name":   person.find("name").text,
            "height": float(person.find("height").text),
            "weight": float(person.find("weight").text),
        })
    return pd.DataFrame(rows)

def extract():
    frames = []
    for f in glob.glob("*.csv"):
        if f != TARGET:
            frames.append(extract_from_csv(f))
    frames += [extract_from_json(f) for f in glob.glob("*.json")]
    frames += [extract_from_xml(f)  for f in glob.glob("*.xml")]
    return pd.concat(frames, ignore_index=True)

def transform(df):
    df["height"] = round(df["height"] * 0.0254, 2)     # inches -> metres
    df["weight"] = round(df["weight"] * 0.45359237, 2) # pounds -> kg
    return df

def load(df, path): df.to_csv(path, index=False)

def log(msg):
    ts = datetime.now().strftime("%Y-%h-%d-%H:%M:%S")
    with open(LOG_FILE, "a") as f:
        f.write(f"{ts},{msg}\n")

log("ETL started")
log("Extract started"); data = extract(); log("Extract done")
log("Transform started"); data = transform(data); log("Transform done")
log("Load started"); load(data, TARGET); log("Load done")
log("ETL finished")
```

## Scraping a table
```python
import requests
from bs4 import BeautifulSoup

html = requests.get(url, timeout=10).text
soup = BeautifulSoup(html, "html.parser")
rows = soup.find_all("tbody")[0].find_all("tr")
records = []
for row in rows:
    cols = row.find_all("td")
    if cols:
        records.append({"Name": cols[1].get_text(strip=True),
                        "MC_USD_Billion": float(cols[2].get_text(strip=True).replace(",", ""))})
df = pd.DataFrame(records)

# shortcut
df = pd.read_html(url)[0]
```

## Currency transform with a lookup table
```python
rates = pd.read_csv("exchange_rate.csv").set_index("Currency")["Rate"].to_dict()
for cur in ["GBP", "EUR", "INR"]:
    df[f"MC_{cur}_Billion"] = (df["MC_USD_Billion"] * rates[cur]).round(2)
```

## Load to SQLite and query
```python
import sqlite3
conn = sqlite3.connect("Banks.db")
df.to_sql("Largest_banks", conn, if_exists="replace", index=False)
print(pd.read_sql("SELECT Name FROM Largest_banks LIMIT 5", conn))
print(pd.read_sql("SELECT AVG(MC_GBP_Billion) FROM Largest_banks", conn))
conn.close()
```

## Logging module (better than a hand-written log)
```python
import logging
logging.basicConfig(filename="etl.log", level=logging.INFO,
                    format="%(asctime)s %(levelname)s %(message)s")
logging.info("Extract done: %d rows", len(df))
```
