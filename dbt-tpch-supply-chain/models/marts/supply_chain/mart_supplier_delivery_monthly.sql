-- Grain: one row per supplier per month of receipt.
-- Trend view behind the scorecard: is a supplier getting better or worse?
with order_lines as (

    select * from {{ ref('fct_order_lines') }}

),

monthly as (

    select
        supplier_key,
        date_trunc('month', receipt_date)::date as receipt_month,
        count(*) as order_lines,
        sum(quantity) as quantity_delivered,
        sum(supply_cost_amount) as spend_amount,
        count_if(is_on_time) as on_time_lines,
        count_if(is_returned) as returned_lines,
        avg(delay_days) as avg_delay_days

    from order_lines
    group by 1, 2

)

select
    {{ dbt_utils.generate_surrogate_key(['supplier_key', 'receipt_month']) }} as supplier_month_id,
    supplier_key,
    receipt_month,
    order_lines,
    quantity_delivered,
    spend_amount,
    on_time_lines,
    returned_lines,
    {{ safe_ratio('on_time_lines', 'order_lines') }} as on_time_rate,
    {{ safe_ratio('returned_lines', 'order_lines') }} as return_rate,
    round(avg_delay_days, 2) as avg_delay_days,
    -- 3-month rolling on-time rate, weighted by line count
    {{ safe_ratio(
        'sum(on_time_lines) over (partition by supplier_key order by receipt_month rows between 2 preceding and current row)',
        'sum(order_lines) over (partition by supplier_key order by receipt_month rows between 2 preceding and current row)'
    ) }} as on_time_rate_3m_rolling

from monthly
