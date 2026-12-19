"""
TPC-H ANALYTICS PROJECT
PART 4a - Snowpark Python analytics

  4.1 Customer RFM segmentation   -> REPORTS.CUSTOMER_RFM_SCORES
  4.2 Monthly sales trend analysis -> REPORTS.MONTHLY_SALES_TREND + 04_sales_trend.png
  4.3 Snowpark Python UDF demo     -> net price check against LINEITEM_SILVER

How to run
----------
Locally:
    pip install -r requirements.txt
    export SNOWFLAKE_ACCOUNT=<org-account>       # e.g. abcdefg-xy12345
    export SNOWFLAKE_USER=<user>
    export SNOWFLAKE_PASSWORD=<password>         # or SNOWFLAKE_AUTHENTICATOR=externalbrowser
    python src/04_snowpark.py

In a Snowsight Workspace (Python file): just press Run - the active
session is picked up automatically, no password needed.

In a legacy Snowsight Python worksheet:
    paste this file, set the handler to `main`, add package `matplotlib`
    (the chart is skipped if matplotlib is missing).
"""

import os

from snowflake.snowpark import Session, Window
from snowflake.snowpark.functions import (
    avg,
    coalesce,
    col,
    concat,
    count,
    current_date,
    date_trunc,
    datediff,
    lag,
    lit,
    max as max_,
    ntile,
    round as round_,
    sum as sum_,
    when,
)
from snowflake.snowpark.types import FloatType

DATABASE = "TPCH_ANALYTICS_DB"
SILVER = f"{DATABASE}.ANALYTICS"
GOLD = f"{DATABASE}.REPORTS"
try:
    CHART_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "04_sales_trend.png")
except NameError:  # Snowsight worksheets have no __file__
    CHART_FILE = "/tmp/04_sales_trend.png"


# ----------------------------------------------------------------------------
# Session
# ----------------------------------------------------------------------------
def get_session() -> Session:
    """Create a Snowpark session from environment variables."""
    params = {
        "account": os.environ["SNOWFLAKE_ACCOUNT"],
        "user": os.environ["SNOWFLAKE_USER"],
        "password": os.environ.get("SNOWFLAKE_PASSWORD"),
        "authenticator": os.environ.get("SNOWFLAKE_AUTHENTICATOR"),
        "role": os.environ.get("SNOWFLAKE_ROLE", "TPCH_DEVELOPER"),
        "warehouse": os.environ.get("SNOWFLAKE_WAREHOUSE", "TPCH_WH"),
        "database": DATABASE,
        "schema": "REPORTS",
    }
    params = {k: v for k, v in params.items() if v}  # drop unset options
    return Session.builder.configs(params).create()


# ----------------------------------------------------------------------------
# 4.1 Customer RFM segmentation
# ----------------------------------------------------------------------------
def customer_rfm_segmentation(session: Session):
    """
    Recency  = days since last order        (lower is better)
    Frequency = number of orders             (higher is better)
    Monetary  = total spent                  (higher is better)
    Each metric is scored 1-5 with NTILE(5) over the customers who bought.
    """
    customers = session.table(f"{SILVER}.CUSTOMER_SILVER")
    orders = session.table(f"{SILVER}.ORDERS_SILVER")

    # Calculate RFM metrics (left join keeps customers without orders)
    rfm_df = (
        customers.join(orders, customers["C_CUSTKEY"] == orders["O_CUSTKEY"], "left")
        .group_by("C_CUSTKEY", "C_NAME", "C_NATION_NAME", "C_REGION_NAME", "C_MKTSEGMENT")
        .agg(
            max_("O_ORDERDATE").alias("LAST_ORDER_DATE"),
            count("O_ORDERKEY").alias("FREQUENCY"),
            coalesce(sum_("O_TOTALPRICE"), lit(0)).alias("MONETARY"),
        )
        # NB: TPC-H orders end in 1998, so recency vs today is ~10,000 days.
        # The 1-5 scores are relative (NTILE), so the ranking is still valid.
        .with_column("RECENCY_DAYS", datediff("day", col("LAST_ORDER_DATE"), current_date()))
    )

    # Score only customers that bought something.
    # In TPC-H about 1/3 of customers never order; scoring them with NTILE
    # would push them into buckets meant for real (low) buyers.
    buyers = rfm_df.filter(col("FREQUENCY") > 0)
    non_buyers = rfm_df.filter(col("FREQUENCY") == 0)

    buyers = (
        buyers
        .with_column("R_SCORE", ntile(lit(5)).over(Window.order_by(col("RECENCY_DAYS").desc())))
        .with_column("F_SCORE", ntile(lit(5)).over(Window.order_by(col("FREQUENCY").asc())))
        .with_column("M_SCORE", ntile(lit(5)).over(Window.order_by(col("MONETARY").asc())))
    )
    r, f, m = col("R_SCORE"), col("F_SCORE"), col("M_SCORE")
    buyers = buyers.with_column(
        "SEGMENT",
        when((r >= 4) & (f >= 4) & (m >= 4), lit("Champions"))
        .when((r >= 3) & (f >= 3), lit("Loyal Customers"))
        .when((r >= 4) & (f <= 2), lit("Promising"))
        .when((r <= 2) & (f >= 3), lit("At Risk"))
        .when((r <= 2) & (f <= 2), lit("Hibernating"))
        .otherwise(lit("Need Attention")),
    )

    non_buyers = (
        non_buyers
        .with_column("R_SCORE", lit(0))
        .with_column("F_SCORE", lit(0))
        .with_column("M_SCORE", lit(0))
        .with_column("SEGMENT", lit("No Purchase"))
    )

    rfm_scored = buyers.union_all_by_name(non_buyers).with_column(
        "RFM_SCORE",
        concat(col("R_SCORE").cast("string"), col("F_SCORE").cast("string"), col("M_SCORE").cast("string")),
    )

    # Save to Gold
    rfm_scored.write.mode("overwrite").save_as_table(f"{GOLD}.CUSTOMER_RFM_SCORES")
    result = session.table(f"{GOLD}.CUSTOMER_RFM_SCORES")

    print("✅ RFM Segmentation completed!")
    print(f"   Total customers processed: {result.count()}")
    result.sort(col("MONETARY").desc()).show(10)

    # Segment summary (main insight table)
    summary = (
        result.group_by("SEGMENT")
        .agg(
            count("C_CUSTKEY").alias("CUSTOMERS"),
            round_(avg("FREQUENCY"), 1).alias("AVG_ORDERS"),
            round_(avg("MONETARY"), 0).alias("AVG_SPENT"),
            round_(sum_("MONETARY") / lit(1e6), 1).alias("TOTAL_SPENT_MILLION"),
        )
        .sort(col("TOTAL_SPENT_MILLION").desc())
    )
    print("📊 RFM segments:")
    summary.show()
    return summary


# ----------------------------------------------------------------------------
# 4.2 Sales trend analysis
# ----------------------------------------------------------------------------
def analyze_sales_trend(session: Session):
    """Analyze monthly sales trends: revenue, orders, AOV, MoM and YoY growth."""
    orders = session.table(f"{SILVER}.ORDERS_SILVER")

    # Monthly aggregation
    monthly_sales = (
        orders.with_column("MONTH", date_trunc("month", col("O_ORDERDATE")))
        .group_by("MONTH")
        .agg(
            count("O_ORDERKEY").alias("ORDER_COUNT"),
            sum_("O_TOTALPRICE").alias("TOTAL_REVENUE"),
            round_(avg("O_TOTALPRICE"), 2).alias("AVG_ORDER_VALUE"),
        )
    )

    # Growth metrics with window functions (computed in Snowflake, not pandas)
    w = Window.order_by("MONTH")
    monthly_sales = (
        monthly_sales
        .with_column("PREV_MONTH_REVENUE", lag("TOTAL_REVENUE", 1).over(w))
        .with_column("SAME_MONTH_LAST_YEAR", lag("TOTAL_REVENUE", 12).over(w))
        .with_column(
            "MOM_GROWTH_PCT",
            round_((col("TOTAL_REVENUE") / col("PREV_MONTH_REVENUE") - lit(1)) * lit(100), 2),
        )
        .with_column(
            "YOY_GROWTH_PCT",
            round_((col("TOTAL_REVENUE") / col("SAME_MONTH_LAST_YEAR") - lit(1)) * lit(100), 2),
        )
        .sort("MONTH")
    )
    monthly_sales.write.mode("overwrite").save_as_table(f"{GOLD}.MONTHLY_SALES_TREND")
    print("✅ Monthly sales trend saved to REPORTS.MONTHLY_SALES_TREND")

    # Convert to pandas for visualization
    df_pandas = monthly_sales.to_pandas()
    df_pandas["MONTH"] = df_pandas["MONTH"].astype("datetime64[ns]")

    # Keep the TPC-H period only (1992-01 .. 1998-07). Orders stop on 1998-08-02,
    # so 1998-08 is a partial month, and test batches from Part 2 are years later.
    tpch = df_pandas[df_pandas["MONTH"] < "1998-08-01"].copy()
    tpch["REVENUE_M"] = tpch["TOTAL_REVENUE"].astype(float) / 1e6
    tpch["ROLLING_3M"] = tpch["REVENUE_M"].rolling(3).mean()

    yearly = (
        tpch.assign(YEAR=tpch["MONTH"].dt.year)
        .groupby("YEAR")
        .agg(ORDERS=("ORDER_COUNT", "sum"), REVENUE_M=("REVENUE_M", "sum"), MONTHS=("MONTH", "count"))
        .round(1)
    )
    print("📅 Revenue per year (million):")
    print(yearly.to_string())

    best = tpch.loc[tpch["REVENUE_M"].idxmax()]
    worst = tpch.loc[tpch["REVENUE_M"].idxmin()]
    print(f"   Best month : {best['MONTH']:%Y-%m}  ({best['REVENUE_M']:.1f} M)")
    print(f"   Worst month: {worst['MONTH']:%Y-%m}  ({worst['REVENUE_M']:.1f} M)")

    _plot_sales_trend(tpch)
    return monthly_sales


def _plot_sales_trend(df):
    """Save a revenue + order count chart. Skipped if matplotlib is unavailable."""
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print("ℹ️ matplotlib not installed - chart skipped")
        return

    fig, ax1 = plt.subplots(figsize=(12, 5))
    ax1.plot(df["MONTH"], df["REVENUE_M"], color="#2a6fdb", linewidth=1, alpha=0.5, label="Monthly revenue")
    ax1.plot(df["MONTH"], df["ROLLING_3M"], color="#2a6fdb", linewidth=2.5, label="3-month rolling avg")
    ax1.set_ylabel("Revenue (million)")
    ax1.set_title("TPC-H monthly sales trend, 1992 – Jul 1998")
    ax1.grid(axis="y", alpha=0.3)

    ax2 = ax1.twinx()
    ax2.bar(df["MONTH"], df["ORDER_COUNT"], width=20, color="#999999", alpha=0.25, label="Orders")
    ax2.set_ylabel("Orders")

    lines = ax1.get_legend_handles_labels()
    bars = ax2.get_legend_handles_labels()
    ax1.legend(lines[0] + bars[0], lines[1] + bars[1], loc="lower left", frameon=False)
    fig.tight_layout()
    try:
        fig.savefig(CHART_FILE, dpi=150)
        print(f"🖼  Chart saved: {CHART_FILE}")
    except OSError:
        print("ℹ️ could not write the chart file here (read-only file system)")
    plt.close(fig)


# ----------------------------------------------------------------------------
# 4.3 Snowpark Python UDF demo
# ----------------------------------------------------------------------------
def python_udf_demo(session: Session):
    """Register a temporary Python UDF and check it against L_NET_PRICE in Silver."""

    def net_price(extended_price: float, discount: float) -> float:
        # Decimal + ROUND_HALF_UP matches Snowflake's ROUND on NUMBER exactly.
        # (Plain float round() gives 0.01 differences on half-cent values,
        #  e.g. 67972.95 -> 67972.94, because of binary floating point.)
        from decimal import Decimal, ROUND_HALF_UP
        if extended_price is None or discount is None:
            return None
        value = Decimal(str(extended_price)) * (1 - Decimal(str(discount)))
        return float(value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))

    net_price_udf = session.udf.register(
        net_price,
        name="TMP_NET_PRICE",
        return_type=FloatType(),
        input_types=[FloatType(), FloatType()],
        is_permanent=False,
        replace=True,
    )

    lines = session.table(f"{SILVER}.LINEITEM_SILVER").limit(100000)
    checked = lines.with_column(
        "PY_NET_PRICE",
        net_price_udf(col("L_EXTENDEDPRICE").cast("float"), col("L_DISCOUNT").cast("float")),
    )
    mismatches = checked.filter(
        (col("PY_NET_PRICE") - col("L_NET_PRICE").cast("float") > 0.01)
        | (col("L_NET_PRICE").cast("float") - col("PY_NET_PRICE") > 0.01)
    ).count()
    print(f"✅ Python UDF check on 100,000 line items: {mismatches} mismatches with L_NET_PRICE")
    checked.select("L_ORDERKEY", "L_LINENUMBER", "L_EXTENDEDPRICE", "L_DISCOUNT",
                   "L_NET_PRICE", "PY_NET_PRICE").show(5)


# ----------------------------------------------------------------------------
# Entry points
# ----------------------------------------------------------------------------
def main(session: Session):
    """Handler for a Snowsight Python worksheet; returns the RFM summary."""
    session.use_warehouse("TPCH_WH")
    summary = customer_rfm_segmentation(session)
    analyze_sales_trend(session)
    python_udf_demo(session)
    return summary


def _get_active_session_or_none():
    """Return the session Snowflake provides (Workspaces / notebooks), else None."""
    try:
        from snowflake.snowpark.context import get_active_session
        return get_active_session()
    except Exception:
        return None


if __name__ == "__main__":
    # Inside a Snowflake Workspace / notebook a session already exists and there
    # is no password in the environment -> use it. Locally, build one from env vars.
    active = _get_active_session_or_none()
    if active is not None:
        main(active)
    else:
        snowpark_session = get_session()
        try:
            main(snowpark_session)
        finally:
            snowpark_session.close()
