# Car Sales BI Dashboard

Final project for *BI Dashboards with IBM Cognos Analytics and Google Looker*, IBM / Coursera.

> **Note:** I rebuilt this after finishing the course. The original dashboard was made in Cognos / Looker Studio inside the course lab and wasn't saved. This version recreates the same kind of dashboard in Python so anyone can reproduce it. The data in `data/sample` is **made up**. My graded score was 93% (AI-graded option).

![Dashboard](output/dashboard.png)

## Design
| Question a manager asks | Visual | Why this form |
|---|---|---|
| How are we doing overall? | 4 KPI tiles with change vs last year | A single headline number reads faster than a chart |
| Is revenue growing through the year? | Line chart, this year vs last year | Trend over time, two series on one axis |
| Which models bring the money? | Sorted horizontal bars with labels | Ranking categories; long names fit |
| Which regions grew? | Grouped bars, last year vs this year | Side-by-side comparison per region |

Design rules I followed: insight-first titles, one unit per axis (no dual axes), the same colour always means the same year, light gridlines, and values labelled only where they help.

## Run
```bash
pip install -r requirements.txt
python make_sample_data.py                       # writes data/sample/car_sales.csv
python make_dashboard.py --year 2026             # writes output/dashboard.png
```

## Building the same dashboard in Looker Studio
1. **Create → Report**, add `car_sales.csv` as a data source (File upload).
2. Add a **calculated field** `Revenue = SUM(price_eur)`.
3. Scorecards: Revenue, Record Count, AVG(price_eur), AVG(customer_rating), each with a "previous year" comparison.
4. **Time series**: dimension `sale_date` (month), metric `Revenue`, comparison to the previous year.
5. **Bar chart**: dimension `model`, metric `Revenue`, sorted descending.
6. **Column chart**: dimension `dealer_region`, metric `Record Count`, broken down by year.
7. Add a **date range control** and a **drop-down** for `model` at the top.

In Cognos Analytics: upload the CSV, create a dashboard, drag `price_eur` and `sale_date` onto the canvas (Cognos suggests a line chart), and add the other visuals from the *Visualizations* panel. Then filter with *All tabs filters*.
