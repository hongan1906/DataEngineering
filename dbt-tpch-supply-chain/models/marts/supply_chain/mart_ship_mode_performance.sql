-- Grain: one row per ship mode x order priority.
-- Do urgent orders actually travel faster, and which modes miss their promise dates?
with order_lines as (

    select * from {{ ref('fct_order_lines') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['ship_mode', 'order_priority']) }} as ship_mode_priority_id,
    ship_mode,
    transport_category,
    is_expedited,
    order_priority,
    count(*) as order_lines,
    sum(quantity) as quantity_shipped,
    sum(net_amount) as net_sales_amount,
    round(avg(order_to_ship_days), 2) as avg_order_to_ship_days,
    round(avg(transit_days), 2) as avg_transit_days,
    round(avg(order_to_receipt_days), 2) as avg_lead_time_days,
    {{ safe_ratio('count_if(is_on_time)', 'count(*)') }} as on_time_rate

from order_lines
group by ship_mode, transport_category, is_expedited, order_priority
