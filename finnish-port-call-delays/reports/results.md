# Results


Made by `reports/make_report.py` from the dbt marts. Late = more than 60 minutes after the last estimated arrival (ETA).

**87,040 arrivals** from 01 Jan 2024 to 26 Dec 2026. The delay can be measured for **84,250** of them:
**7.8%** were late and the median delay was **0 minutes**.

**Cargo ships** (container, dry, bulk, tanker) were late in **21.3%** of 27,517 arrivals, **ferries and ro-ro ships** in **0.6%**
of 53,127. Ferries and ro-ro ships follow a timetable, so the port ranking, the trend and the estimate table use cargo ships only.

In 35.5% of all arrivals the actual time equals the estimate to the minute, which can mean the planned time was copied.

## Which ports are late?

Cargo ships only, ports with at least 100 measured arrivals.

![Late arrivals by port](late_by_port.png)

| Port | Measured arrivals | Late % |
|---|---|---|
| Kokkola (Karleby) | 1183 | 49.2 |
| Villmanstrand (Lappeenranta) | 136 | 38.2 |
| Kalajoki | 241 | 33.2 |
| Vasa (Vaasa) | 432 | 29.4 |
| Pori (Bjorneborg) | 1247 | 28.6 |
| Rauma (Raumo) | 2071 | 27.5 |
| Helsinki (Helsingfors) | 2322 | 25.3 |
| Eurajoki (Euraaminne) | 203 | 25.1 |
| Oulu (Uleaborg) | 766 | 23.6 |
| Farjsundet | 211 | 22.7 |
| Skoldvik (Kilpilahti) | 3102 | 22.0 |
| Mariehamn (Maarianhamina) | 142 | 21.8 |
| Kotka | 5293 | 21.5 |
| Kemi/Tornio (Kemi/Tornea) | 645 | 21.2 |
| Pietarsaari (Jakobstad) | 561 | 19.3 |

## Which vessel types are late?

![Late arrivals by vessel type](late_by_vessel_type.png)

| Vessel type | Measured arrivals | Late % |
|---|---|---|
| container ship | 3853 | 24.9 |
| dry-bulk vessel | 1960 | 24.7 |
| oil tanker | 1447 | 22.4 |
| chemical tanker | 1257 | 21.2 |
| dry cargo vessel | 15094 | 20.3 |
| tanker | 3119 | 19.7 |
| gas tanker | 787 | 17.5 |
| barge | 341 | 16.4 |
| tug | 901 | 15.9 |
| pusher | 629 | 7.6 |
| pusher barge | 627 | 7.0 |
| other vessel | 1002 | 6.3 |
| roro | 9654 | 2.6 |
| car carrier | 225 | 2.2 |
| passenger vessel | 1751 | 1.0 |
| passenger car ferry | 41497 | 0.1 |

## Is it getting worse?

The chart shows cargo ships. The first and last month can be incomplete.

![Late arrivals per month](late_trend.png)

| Year | Measured arrivals | Late % all | Late % cargo ships | Median delay cargo (min) |
|---|---|---|---|---|
| 2024 | 28084 | 8.4 | 22.2 | 10.0 |
| 2025 | 28321 | 7.5 | 20.4 | 5.0 |
| 2026 | 27845 | 7.4 | 21.2 | 10.0 |

## Does the age of the estimate matter?

Cargo ships only.

| Age of last estimate | Measured arrivals | Late % |
|---|---|---|
| under 6 h | 5228 | 10.0 |
| 6-24 h | 10141 | 21.3 |
| 1-3 days | 9472 | 25.7 |
| 3-7 days | 2416 | 28.2 |
| over 7 days | 260 | 20.0 |

## How much of the data can be used?

| Status | Arrivals | Share % |
|---|---|---|
| measured | 84250 | 96.8 |
| estimate changed after arrival | 2072 | 2.4 |
| no estimate | 689 | 0.8 |
| outlier | 29 | 0.0 |

Source: Fintraffic / digitraffic.fi, CC BY 4.0.
