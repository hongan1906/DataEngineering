-- Grain: one row per order month x order priority.
-- Customer-facing service level: share of orders delivered on time in full.
with orders as (

    select
        *,
        date_trunc('month', order_date)::date as order_month

    from {{ ref('fct_orders') }}
    -- open orders have lines not yet received, so their OTIF is not final
    where order_status = 'fulfilled'

),

monthly as (

    select
        order_month,
        order_priority,
        count(*) as orders,
        count_if(is_otif) as otif_orders,
        sum(on_time_line_count) as on_time_lines,
        sum(line_count) as order_lines,
        avg(order_cycle_days) as avg_order_cycle_days,
        sum(net_amount) as net_sales_amount

    from orders
    group by 1, 2

)

select
    {{ dbt_utils.generate_surrogate_key(['order_month', 'order_priority']) }} as otif_month_id,
    order_month,
    order_priority,
    orders,
    otif_orders,
    {{ safe_ratio('otif_orders', 'orders') }} as otif_rate,
    {{ safe_ratio('on_time_lines', 'order_lines') }} as line_on_time_rate,
    round(avg_order_cycle_days, 2) as avg_order_cycle_days,
    net_sales_amount

from monthly
