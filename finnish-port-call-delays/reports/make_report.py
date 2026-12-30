"""Export the marts as CSV (for Power BI), draw the charts and write reports/results.md.

    python reports/make_report.py
"""
import argparse
from pathlib import Path

import duckdb
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
MARTS = ["fct_port_arrivals", "dim_port", "dim_vessel_type", "mart_port_delays_monthly",
         "mart_vessel_type_delays_yearly", "mart_delay_trend_monthly", "mart_eta_age"]  # fmt: skip
BLUE, GREY = "#1f5f8b", "#9aa5ad"


def table(df):
    head = "| " + " | ".join(df.columns) + " |\n|" + "---|" * len(df.columns) + "\n"
    cells = lambda r: ["–" if pd.isna(v) else f"{v:,.1f}" if isinstance(v, float) else str(v) for v in r]
    return head + "\n".join("| " + " | ".join(cells(r)) + " |" for r in df.itertuples(index=False)) + "\n"


def bars(df, label, value, title, path):
    df = df.iloc[::-1]
    fig, ax = plt.subplots(figsize=(8, 0.42 * len(df) + 1.3))
    b = ax.barh(df[label], df[value], color=BLUE)
    ax.bar_label(b, fmt="%.1f%%", padding=3)
    ax.set_title(title, loc="left", fontweight="bold")
    ax.spines[["top", "right", "bottom"]].set_visible(False)
    ax.set_xticks([])
    ax.margins(x=0.12)
    fig.savefig(path, dpi=130, bbox_inches="tight")
    plt.close(fig)


def main(db, out, exports, min_arrivals, note):
    out, exports = Path(out), Path(exports)
    out.mkdir(exist_ok=True, parents=True)
    exports.mkdir(exist_ok=True, parents=True)
    con = duckdb.connect(str(db), read_only=True)
    con.execute("set schema = 'port_calls'")
    q = lambda sql: con.execute(sql).df()
    for m in MARTS:
        q(f"select * from {m}").to_csv(exports / f"{m}.csv", index=False)

    rate = "round(100.0 * sum(late_arrivals) / nullif(sum(measured_arrivals), 0), 1)"
    total = q("""select count(*) n, min(ata) a, max(ata) b, count(*) filter (is_measured) m, count(*) filter (is_late) l,
                 median(delay_minutes) filter (is_measured) med,
                 100.0 * count(*) filter (is_exact_match) / nullif(count(*) filter (is_measured), 0) ex
                 from fct_port_arrivals""").iloc[0]
    status = q("""select delay_status as "Status", count(*) as "Arrivals",
                  100.0 * count(*) / sum(count(*)) over () as "Share %" from fct_port_arrivals group by 1 order by 2 desc""")
    ports = q(f"""select port_name as "Port", cast(sum(measured_arrivals) as int) as "Measured arrivals", {rate} as "Late %"
                  from mart_port_delays_monthly where is_cargo group by 1 having sum(measured_arrivals) >= {min_arrivals}
                  order by 3 desc, 2 desc limit 15""")
    types = q(f"""select vessel_type as "Vessel type", cast(sum(measured_arrivals) as int) as "Measured arrivals", {rate} as "Late %"
                  from mart_vessel_type_delays_yearly group by 1 having sum(measured_arrivals) >= {min_arrivals} order by 3 desc""")
    years = q("""select cast(extract(year from arrival_month) as int) as "Year", count(*) filter (is_measured) as "Measured arrivals",
                 round(100.0 * count(*) filter (is_late) / nullif(count(*) filter (is_measured), 0), 1) as "Late % all",
                 round(100.0 * count(*) filter (is_late and is_cargo) / nullif(count(*) filter (is_measured and is_cargo), 0), 1) as "Late % cargo ships",
                 median(delay_minutes) filter (is_measured and is_cargo) as "Median delay cargo (min)"
                 from fct_port_arrivals join dim_vessel_type using (vessel_type_code) group by 1 order by 1""")
    age = q(f"""select eta_age as "Age of last estimate", cast(sum(measured_arrivals) as int) as "Measured arrivals", {rate} as "Late %"
                from mart_eta_age where is_cargo group by bucket_no, 1 order by bucket_no""")
    trend = q("""select arrival_month, late_rate_pct from mart_delay_trend_monthly
                 where vessel_group = 'Cargo ships' order by 1""")

    group = lambda where: q(f"""select count(*) filter (is_measured) m,
        coalesce(100.0 * count(*) filter (is_late) / nullif(count(*) filter (is_measured), 0), 0) r
        from fct_port_arrivals join dim_vessel_type using (vessel_type_code) where {where}""").astype({"m": int}).iloc[0]
    cargo, timetable = group("is_cargo"), group("vessel_group in ('Passenger and ferry', 'Ro-ro and car carrier')")

    if len(ports):
        bars(ports, "Port", "Late %", "Cargo ships more than 1 hour late, by port", out / "late_by_port.png")
    if len(types):
        bars(types, "Vessel type", "Late %", "Share of arrivals more than 1 hour late, by vessel type", out / "late_by_vessel_type.png")
    fig, ax = plt.subplots(figsize=(9, 3.6))
    x = pd.to_datetime(trend.arrival_month)
    ax.plot(x, trend.late_rate_pct, color=GREY, marker="o", ms=3, lw=1, label="month")
    if len(trend) >= 12:
        ax.plot(x, trend.late_rate_pct.rolling(12).mean(), color=BLUE, lw=2.5, label="12-month average")
        ax.legend(frameon=False)
    ax.set_ylim(bottom=0)
    ax.set_title("Late cargo ships per month, all ports (%)", loc="left", fontweight="bold")
    ax.spines[["top", "right"]].set_visible(False)
    fig.savefig(out / "late_trend.png", dpi=130, bbox_inches="tight")
    plt.close(fig)

    chart = lambda f, alt: f"![{alt}]({f})\n\n" if (out / f).exists() else ""
    (out / "results.md").write_text(f"""# Results

{f'> **{note}**' + chr(10) * 2 if note else ''}Made by `reports/make_report.py` from the dbt marts. Late = more than 60 minutes after the last estimated arrival (ETA).

**{total.n:,} arrivals** from {total.a:%d %b %Y} to {total.b:%d %b %Y}. The delay can be measured for **{total.m:,}** of them:
**{100 * total.l / max(total.m, 1):.1f}%** were late and the median delay was **{total.med:.0f} minutes**.

**Cargo ships** (container, dry, bulk, tanker) were late in **{cargo.r:.1f}%** of {cargo.m:,.0f} arrivals, **ferries and ro-ro ships** in **{timetable.r:.1f}%**
of {timetable.m:,.0f}. Ferries and ro-ro ships follow a timetable, so the port ranking, the trend and the estimate table use cargo ships only.

In {total.ex:.1f}% of all arrivals the actual time equals the estimate to the minute, which can mean the planned time was copied.

## Which ports are late?

Cargo ships only, ports with at least {min_arrivals} measured arrivals.

{chart('late_by_port.png', 'Late arrivals by port')}{table(ports)}
## Which vessel types are late?

{chart('late_by_vessel_type.png', 'Late arrivals by vessel type')}{table(types)}
## Is it getting worse?

The chart shows cargo ships. The first and last month can be incomplete.

{chart('late_trend.png', 'Late arrivals per month')}{table(years)}
## Does the age of the estimate matter?

Cargo ships only.

{table(age)}
## How much of the data can be used?

{table(status)}
Source: Fintraffic / digitraffic.fi, CC BY 4.0.
""", encoding="utf-8")
    print(f"Wrote {out / 'results.md'} and {len(MARTS)} CSV files to {exports}")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--db", default=ROOT / "warehouse.duckdb")
    p.add_argument("--out", default=ROOT / "reports")
    p.add_argument("--exports", default=ROOT / "exports")
    p.add_argument("--min-arrivals", type=int, default=100)
    p.add_argument("--note", default="")
    a = p.parse_args()
    main(a.db, a.out, a.exports, a.min_arrivals, a.note)
