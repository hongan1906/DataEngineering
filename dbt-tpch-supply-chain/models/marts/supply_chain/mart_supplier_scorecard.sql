-- Grain: one row per supplier.
-- Scores each supplier on delivery reliability, lateness and quality (returns)
-- against all other suppliers, and assigns a sourcing tier.
with order_lines as (

    select * from {{ ref('fct_order_lines') }}

),

suppliers as (

    select * from {{ ref('dim_suppliers') }}

),

kpis as (

    select
        supplier_key,
        count(*) as order_lines,
        count(distinct order_key) as orders,
        sum(quantity) as quantity_delivered,
        sum(net_amount) as net_sales_amount,
        sum(supply_cost_amount) as spend_amount,
        {{ safe_ratio('count_if(is_on_time)', 'count(*)') }} as on_time_rate,
        round(avg(iff(not is_on_time, delay_days, null)), 2) as avg_days_late_when_late,
        round(avg(transit_days), 2) as avg_transit_days,
        round(avg(order_to_receipt_days), 2) as avg_lead_time_days,
        {{ safe_ratio('count_if(is_returned)', 'count(*)') }} as return_rate

    from order_lines
    group by 1

),

ranked as (

    select
        *,
        -- 1 = best supplier on that measure, 0 = worst
        percent_rank() over (order by on_time_rate) as on_time_rank,
        -- a supplier with no late lines (null) counts as 0 days late
        percent_rank() over (order by coalesce(avg_days_late_when_late, 0) desc) as lateness_rank,
        percent_rank() over (order by return_rate desc) as quality_rank

    from kpis

),

scored as (

    select
        *,
        round(100 * (0.5 * on_time_rank + 0.3 * lateness_rank + 0.2 * quality_rank), 1)
            as supplier_score

    from ranked

)

select
    suppliers.supplier_key,
    suppliers.supplier_name,
    suppliers.supplier_nation,
    suppliers.supplier_region,
    suppliers.parts_supplied,

    scored.order_lines,
    scored.orders,
    scored.quantity_delivered,
    scored.net_sales_amount,
    scored.spend_amount,
    scored.on_time_rate,
    scored.avg_days_late_when_late,
    scored.avg_transit_days,
    scored.avg_lead_time_days,
    scored.return_rate,
    scored.supplier_score,
    case
        when scored.supplier_score >= 75 then 'A - preferred'
        when scored.supplier_score >= 50 then 'B - approved'
        when scored.supplier_score >= 25 then 'C - monitor'
        else 'D - review'
    end as supplier_tier

from suppliers
inner join scored
    on suppliers.supplier_key = scored.supplier_key
