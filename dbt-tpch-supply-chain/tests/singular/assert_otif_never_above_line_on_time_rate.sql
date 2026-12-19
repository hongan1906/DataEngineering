-- Business rule: an order is OTIF only if ALL its lines are on time, so the
-- order-level OTIF rate can never be higher than the line-level on-time rate.
select
    order_month,
    order_priority,
    otif_rate,
    line_on_time_rate

from {{ ref('mart_otif_monthly') }}
where otif_rate > line_on_time_rate
