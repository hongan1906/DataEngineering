# Course 10 — BI dashboard cheat sheet

## Cognos Analytics — steps
1. **Upload data**: New → Upload files (CSV/XLSX) or connect a data server.
2. **Create dashboard**: New → Dashboard → choose template (tabbed / infographic).
3. **Add a visualisation**: drag a column from *Selected sources* to the canvas, or pick from *Visualizations* and fill the slots (Bars, Length, Colour…).
4. **Filter**: drag a column to *This tab filters* / *All tabs filters*, or click a data point to cross-filter.
5. **Calculations**: in the data module, *Create calculation* (e.g. `[price] * [quantity]`).
6. **Share/export**: Share → link, or export as PDF.
- Assistant: type "show sales by category" to get a suggested chart.

## Looker Studio — steps
1. **Create → Report**, add a **data source** (Google Sheets, file upload, BigQuery, MySQL/PostgreSQL connector).
2. **Add a chart** (Time series, Bar, Pie, Scorecard, Table, Geo map); set **Dimension** and **Metric**.
3. **Controls**: Date range control, Drop-down list (filter by country/category).
4. **Calculated field**: Resource → Manage data sources → Edit → Add a field, e.g. `SUM(price * quantity)`; `CASE WHEN ... THEN ... END`.
5. **Style**: theme, consistent colours; **Share** with view access.

## Common calculated fields (Looker Studio syntax)
```text
Revenue            = price * quantity
Year               = YEAR(order_date)
Quarter label      = CONCAT("Q", CAST(QUARTER(order_date) AS TEXT))
On-time flag       = CASE WHEN delivered_date <= promised_date THEN 1 ELSE 0 END
On-time %          = SUM(On-time flag) / COUNT(order_id)
```

## SQL to prepare dashboard data (from the warehouse)
```sql
-- monthly sales for one year
SELECT d.month, SUM(f.price) AS sales
FROM softcartFactSales f JOIN softcartDimDate d USING (dateid)
WHERE d.year = 2020 GROUP BY d.month ORDER BY d.month;

-- category split
SELECT c.category, SUM(f.price) AS sales
FROM softcartFactSales f JOIN softcartDimCategory c USING (categoryid)
GROUP BY c.category;
```

## Same charts in Python (no BI licence)
```python
import pandas as pd, matplotlib.pyplot as plt
df = pd.read_csv("ecommerce.csv")
df[df.year == 2020].groupby("month")["price"].sum().plot(kind="line", marker="o", title="Monthly sales 2020")
df.groupby("category")["price"].sum().plot(kind="pie", autopct="%1.0f%%")
df[df.category == "Mobile"].groupby("quarter")["price"].sum().plot(kind="bar")
plt.show()
```
See `14-data-engineering-capstone/project/04-dashboard/make_charts.py` for the full version.

## Design checklist
- [ ] Title states the insight
- [ ] Units and periods labelled
- [ ] Max ~6 charts per page
- [ ] Consistent colours per category
- [ ] Filters for time and the main dimension
- [ ] Target or comparison shown for each KPI
