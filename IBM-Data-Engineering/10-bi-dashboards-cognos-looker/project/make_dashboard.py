"""Rebuild a BI dashboard in Python: KPI tiles + trend + category + region comparison.

Usage:  python make_dashboard.py --data data/sample/car_sales.csv --year 2026
"""
import argparse
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd

SERIES = ["#257de0", "#f47230"]          # categorical slots 1-2 (fixed order)
TEXT, TEXT2, GRID = "#191919", "#666666", "#e6e6e6"


def style(ax, title):
    ax.set_title(title, loc="left", fontsize=11, color=TEXT, fontweight="bold")
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    for side in ("left", "bottom"):
        ax.spines[side].set_color(GRID)
    ax.tick_params(colors=TEXT2, labelsize=9)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)


def kpi(ax, label, value, note):
    ax.axis("off")
    ax.text(0, 0.72, label, fontsize=10, color=TEXT2, transform=ax.transAxes)
    ax.text(0, 0.25, value, fontsize=24, color=TEXT, fontweight="bold", transform=ax.transAxes)
    ax.text(0, 0.02, note, fontsize=9, color=TEXT2, transform=ax.transAxes)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", type=Path, default=Path("data/sample/car_sales.csv"))
    p.add_argument("--year", type=int, default=2026)
    p.add_argument("--out", type=Path, default=Path("output/dashboard.png"))
    a = p.parse_args()

    df = pd.read_csv(a.data, parse_dates=["sale_date"])
    df["year"], df["month"] = df.sale_date.dt.year, df.sale_date.dt.month
    cur, prev = df[df.year == a.year], df[df.year == a.year - 1]

    rev, rev_prev = cur.price_eur.sum(), prev.price_eur.sum()
    fig = plt.figure(figsize=(14, 8.5), facecolor="white")
    gs = fig.add_gridspec(3, 4, height_ratios=[0.55, 1.4, 1.4], hspace=0.55, wspace=0.35)
    fig.suptitle(f"Car sales dashboard — {a.year}", x=0.06, y=0.98, ha="left",
                 fontsize=16, fontweight="bold", color=TEXT)
    fig.text(0.06, 0.935, "Made-up sample data (rebuild of the course dashboard)", fontsize=9, color=TEXT2)

    kpi(fig.add_subplot(gs[0, 0]), "Revenue", f"€{rev/1e6:.1f}M", f"{(rev/rev_prev-1):+.0%} vs {a.year-1}")
    kpi(fig.add_subplot(gs[0, 1]), "Cars sold", f"{len(cur):,}", f"{(len(cur)/len(prev)-1):+.0%} vs {a.year-1}")
    kpi(fig.add_subplot(gs[0, 2]), "Average price", f"€{cur.price_eur.mean():,.0f}", "per car")
    kpi(fig.add_subplot(gs[0, 3]), "Customer rating", f"{cur.customer_rating.mean():.2f} / 5",
        f"{(cur.customer_rating >= 4).mean():.0%} rated 4 or more")

    # Trend: monthly revenue, this year vs last year (same axis, same unit)
    ax = fig.add_subplot(gs[1, :])
    months = range(1, 13)
    labels = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    for d, yr, color in ((prev, a.year - 1, SERIES[1]), (cur, a.year, SERIES[0])):
        m = d.groupby("month").price_eur.sum().reindex(months, fill_value=0) / 1e6
        ax.plot(labels, m.values, color=color, linewidth=2, marker="o", markersize=4)
        ax.text(11.15, m.values[-1], str(yr), color=TEXT, fontsize=9, va="center")
    ax.set_ylabel("Revenue (€M)", color=TEXT2, fontsize=9)
    ax.set_ylim(bottom=0)
    style(ax, "Monthly revenue: this year vs last year")

    # Category: revenue by model (sorted bars, one colour = one series)
    ax = fig.add_subplot(gs[2, :2])
    by_model = cur.groupby("model").price_eur.sum().sort_values() / 1e6
    ax.barh(by_model.index, by_model.values, color=SERIES[0], height=0.6)
    for y, v in enumerate(by_model.values):
        ax.text(v, y, f" €{v:.1f}M", va="center", fontsize=9, color=TEXT)
    ax.grid(axis="x", color=GRID); ax.grid(axis="y", visible=False)
    style(ax, "Revenue by model")
    ax.grid(axis="y", visible=False)

    # Region: cars sold by dealer region, this year vs last year
    ax = fig.add_subplot(gs[2, 2:])
    regions = sorted(df.dealer_region.unique())
    c_now = cur.groupby("dealer_region").size().reindex(regions)
    c_prev = prev.groupby("dealer_region").size().reindex(regions)
    x = range(len(regions)); w = 0.36
    ax.bar([i - w/2 - 0.01 for i in x], c_prev.values, w, color=SERIES[1], label=str(a.year - 1))
    ax.bar([i + w/2 + 0.01 for i in x], c_now.values, w, color=SERIES[0], label=str(a.year))
    ax.set_xticks(list(x), regions)
    ax.legend(frameon=False, fontsize=9, loc="lower right", bbox_to_anchor=(1, 1.0), ncols=2)
    style(ax, "Cars sold by dealer region")

    a.out.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(a.out, dpi=110, bbox_inches="tight")
    print("saved", a.out)


if __name__ == "__main__":
    main()
