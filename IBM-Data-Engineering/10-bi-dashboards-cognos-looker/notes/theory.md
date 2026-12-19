# Course 10 — BI Dashboards with IBM Cognos Analytics and Google Looker Studio: theory review

## 1. Business intelligence
- **BI** turns data into information for decisions: reports, dashboards, ad-hoc analysis.
- **Report** = detailed, often static, for reading. **Dashboard** = visual overview of key metrics on one screen, often interactive.
- Types of analysis: **descriptive** (what happened), **diagnostic** (why), **predictive** (what will happen), **prescriptive** (what to do).

## 2. KPIs
- **KPI** = measurable value showing progress toward a business goal (e.g. on-time delivery %, monthly sales, inventory turns).
- Good KPI: tied to a goal, clearly defined (formula, period), has a target, owned by someone, actionable.

## 3. Dashboard design principles
- Know the **audience and the question** first; one dashboard = one purpose.
- Most important information **top-left**; summary first, detail on demand.
- Keep it simple: few colours, consistent scales, label units, remove chart junk.
- Use interactivity (filters, drill-down) instead of cramming.
- Give context: targets, previous period, trends.

## 4. Choosing a chart
| Question | Chart |
|---|---|
| Trend over time | Line chart |
| Compare categories | Bar / column chart |
| Part of a whole (few parts) | Pie / donut (use sparingly) or stacked bar |
| Relationship between two measures | Scatter plot |
| Distribution | Histogram, box plot |
| Single headline number | KPI tile / scorecard |
| Geography | Map |
| Many values across two categories | Heat map / table |

## 5. IBM Cognos Analytics
- Enterprise BI on IBM Cloud: upload data (CSV/Excel) or connect to databases.
- Create a **dashboard** by dragging columns onto the canvas; Cognos suggests visualisations.
- Features: **data modules** (prepare/relate data), filters, **drill-through**, tabs, **AI assistant** (ask in natural language), forecasting, stories (animated presentations).

## 6. Google Looker Studio
- Free web BI tool (formerly Data Studio). Connect **data sources** (Google Sheets, BigQuery, CSV upload, MySQL/PostgreSQL connectors).
- Build **reports** with charts, **scorecards**, **controls** (date range, drop-down filters), calculated fields; share by link.
- **Dimensions** (categorical) vs **metrics** (numeric aggregations) — same idea as in a star schema.

## 7. Data storytelling
- Structure: context → finding → implication → recommendation.
- Highlight the one insight per chart in the title ("Mobile sales peaked in Q4"), not just "Sales by quarter".

## Course project
Build a dashboard from a dataset (in the capstone: SoftCart **ecommerce.csv**): monthly sales **line chart** for a year, **pie chart** of sales by category, **bar chart** of quarterly mobile phone sales — in Cognos or Looker Studio.

## Interview questions
1. **Dashboard vs report?** Overview of KPIs, interactive vs detailed listing.
2. **How do you choose a chart?** By the question: trend → line, comparison → bar, relationship → scatter.
3. **What makes a good KPI?** Tied to a goal, defined, has a target and an owner.
4. **Dimension vs metric?** Category to group by vs number to aggregate.
5. **How would you design a dashboard for a procurement manager?** Spend by category/supplier, on-time delivery %, savings vs target, open POs, with filters by period and plant.
