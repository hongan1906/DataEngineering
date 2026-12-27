# Power BI dashboard: build guide

One page that answers: which ports and vessel types arrive late, and is it getting worse?

## 1. Load the data

Run the pipeline first. `reports/make_report.py` writes the CSV files to `exports/`.

**Get data → Text/CSV**: `fct_port_arrivals.csv`, `dim_port.csv`, `dim_vessel_type.csv`.
(On Databricks: **Get data → Azure Databricks** and pick the same tables from `workspace.port_calls`.)

Check the types: `ata` and `eta` are Date/time, `arrival_month` is Date, `delay_minutes` is Whole number,
and `is_measured`, `is_late`, `is_exact_match` and `is_cargo` are True/False.

## 2. Model

Create a date table: `Dates = CALENDAR(DATE(2024,1,1), DATE(2026,12,31))`, mark it as the date table, then connect:

| From | To | Cardinality |
|---|---|---|
| `fct_port_arrivals[port_code]` | `dim_port[port_code]` | many to one |
| `fct_port_arrivals[vessel_type_code]` | `dim_vessel_type[vessel_type_code]` | many to one |
| `fct_port_arrivals[arrival_month]` | `Dates[Date]` | many to one |

## 3. Measures

```dax
Arrivals = COUNTROWS(fct_port_arrivals)

Measured Arrivals = CALCULATE([Arrivals], fct_port_arrivals[is_measured] = TRUE())

Late Arrivals = CALCULATE([Arrivals], fct_port_arrivals[is_late] = TRUE())

Late Rate = DIVIDE([Late Arrivals], [Measured Arrivals])

Median Delay (min) =
CALCULATE(MEDIAN(fct_port_arrivals[delay_minutes]), fct_port_arrivals[is_measured] = TRUE())

Late Rate Last Year = CALCULATE([Late Rate], SAMEPERIODLASTYEAR(Dates[Date]))

Late Rate Change = IF(NOT ISBLANK([Late Rate Last Year]), [Late Rate] - [Late Rate Last Year])
```

## 4. The page

| Visual | Fields |
|---|---|
| 4 cards | Arrivals, Late Rate, Median Delay (min), Late Rate Change |
| Bar chart | `dim_port[port_name]` by Late Rate, filtered to `is_cargo` = True and Measured Arrivals of 100 or more |
| Line chart | `Dates[Date]` (month) by Late Rate and Late Rate Last Year |
| Bar chart | `dim_vessel_type[vessel_type]` by Late Rate |
| Slicers | Year, `dim_vessel_type[vessel_group]`, port |

Check: with no slicer set, the Late Rate card must match the overall number in `reports/results.md`.
Add a small text box: *Source: Fintraffic / digitraffic.fi, CC BY 4.0*.
