-- Grain: one row per part.
-- Procurement view: which parts are exposed – low stock cover compared with other
-- parts, and sourced mostly from suppliers that score poorly on the scorecard?
with order_lines as (

    select * from {{ ref('fct_order_lines') }}

),

parts as (

    select * from {{ ref('dim_parts') }}

),

part_suppliers as (

    select * from {{ ref('stg_tpch__part_suppliers') }}

),

scorecard as (

    select * from {{ ref('mart_supplier_scorecard') }}

),

-- TPC-H is historical (1992-1998), so "the last 12 months" means the
-- 12 months before the newest order in the data, not before today.
window_end as (

    select max(order_date) as last_order_date from order_lines

),

recent_demand as (

    select
        order_lines.part_key,
        sum(order_lines.quantity) as demand_qty_12m,
        count(distinct order_lines.order_key) as orders_12m

    from order_lines
    cross join window_end
    where order_lines.order_date > dateadd('month', -12, window_end.last_order_date)
    group by 1

),

supplier_quality as (

    select
        part_suppliers.part_key,
        count_if(scorecard.supplier_tier in ('C - monitor', 'D - review')) as weak_supplier_count,
        count(*) as approved_supplier_count

    from part_suppliers
    left join scorecard
        on part_suppliers.supplier_key = scorecard.supplier_key
    group by 1

),

coverage as (

    select
        parts.part_key,
        parts.part_name,
        parts.part_type,
        parts.brand,
        parts.supplier_count,
        parts.total_available_qty,
        parts.min_unit_supply_cost,
        parts.max_unit_supply_cost,
        parts.supplier_cost_spread_pct,
        coalesce(recent_demand.demand_qty_12m, 0) as demand_qty_12m,
        coalesce(recent_demand.orders_12m, 0) as orders_12m,
        round(coalesce(recent_demand.demand_qty_12m, 0) / 12, 2) as avg_monthly_demand_qty,
        {{ safe_ratio('parts.total_available_qty', 'recent_demand.demand_qty_12m / 12', 1) }}
            as months_of_coverage,
        {{ safe_ratio('supplier_quality.weak_supplier_count', 'supplier_quality.approved_supplier_count') }}
            as weak_supplier_share

    from parts
    left join recent_demand
        on parts.part_key = recent_demand.part_key
    left join supplier_quality
        on parts.part_key = supplier_quality.part_key

),

flagged as (

    select
        *,
        -- 0 = least stock cover of all parts with demand, 1 = most
        iff(
            months_of_coverage is null,
            null,
            percent_rank() over (
                partition by months_of_coverage is null
                order by months_of_coverage
            )
        ) as coverage_percentile

    from coverage

)

select
    *,
    supplier_count <= 1 as is_single_source,
    coalesce(coverage_percentile <= {{ var('low_coverage_percentile') }}, false) as is_low_coverage,
    coalesce(weak_supplier_share >= {{ var('weak_supplier_share_threshold') }}, false) as is_weak_supplier_base,
    case
        when
            (supplier_count <= 1 or coalesce(weak_supplier_share >= {{ var('weak_supplier_share_threshold') }}, false))
            and coalesce(coverage_percentile <= {{ var('low_coverage_percentile') }}, false)
            then 'high'
        when
            supplier_count <= 1
            or coalesce(weak_supplier_share >= {{ var('weak_supplier_share_threshold') }}, false)
            or coalesce(coverage_percentile <= {{ var('low_coverage_percentile') }}, false)
            then 'medium'
        else 'low'
    end as supply_risk_level

from flagged
