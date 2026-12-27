# Power BI dashboard

Which ports and vessel types arrive late, and is it getting worse?

![Dashboard](dashboard.png)

Open **[Finnish_Port_Call_Delays.pbix](Finnish_Port_Call_Delays.pbix)** in Power BI Desktop. The data is saved in the file.

## Checked against the pipeline

| Check | Dashboard | [results.md](../reports/results.md) |
|---|---|---|
| All vessels, late | 7.8% | 7.8% |
| Cargo ships, late | 21.3% | 21.3% |
| 2026 only: all / cargo | 7.4% / 21.2% | 7.4% / 21.2% |
| Helsinki, cargo ships | 25.3% | 25.3% |

## Model

A star schema: one fact table and three dimensions, all relationships many to one.

| From | To |
|---|---|
| `fct_port_arrivals[port_code]` | `dim_port[port_code]` |
| `fct_port_arrivals[vessel_type_code]` | `dim_vessel_type[vessel_type_code]` |
| `fct_port_arrivals[arrival_month]` | `Dates[Date]` |

`Dates` is a calculated table, so a month can be compared with the same month a year before.

## Measures

```dax
Arrivals = COUNTROWS(fct_port_arrivals)

Measured Arrivals = CALCULATE([Arrivals], fct_port_arrivals[is_measured] = TRUE())

Late Arrivals = CALCULATE([Arrivals], fct_port_arrivals[is_late] = TRUE())

Late Rate = DIVIDE([Late Arrivals], [Measured Arrivals])

Late Rate (100+ arrivals) = IF([Measured Arrivals] >= 100, [Late Rate])

Late Rate Cargo = CALCULATE([Late Rate], KEEPFILTERS(dim_vessel_type[is_cargo] = TRUE()))

Late Rate Cargo (100+ arrivals) =
IF(CALCULATE([Measured Arrivals], KEEPFILTERS(dim_vessel_type[is_cargo] = TRUE())) >= 100, [Late Rate Cargo])

Late Rate Cargo Last Year = CALCULATE([Late Rate Cargo], SAMEPERIODLASTYEAR(Dates[Date]))

Median Delay Cargo (min) =
CALCULATE(MEDIAN(fct_port_arrivals[delay_minutes]), fct_port_arrivals[is_measured] = TRUE(),
    KEEPFILTERS(dim_vessel_type[is_cargo] = TRUE()))
```

- `DIVIDE` returns blank instead of an error when a port has no measured arrivals.
- `KEEPFILTERS` keeps the vessel filter on the page, so choosing only ferries does not show cargo numbers.
- The "100+ arrivals" measures hide small ports and rare vessel types, where a few ships would change the rate a lot.

## Refresh the data

1. Run the pipeline, or download `port-calls-raw-and-exports` from the full run in GitHub Actions. The CSV files are in `exports/`.
2. In Power BI: **Transform data → Data source settings → Change source**, and choose your copies of `fct_port_arrivals.csv`,
   `dim_port.csv` and `dim_vessel_type.csv`.
3. **Refresh**. If `dim_port` shows Column1, Column2 and Column3, use **Use First Row as Headers** in Power Query.

Source: Fintraffic / digitraffic.fi, CC BY 4.0.
