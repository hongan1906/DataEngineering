-- Grain: one row per order, rolled up from its lines.
with order_lines as (

    select * from {{ ref('fct_order_lines') }}

),

orders as (

    select * from {{ ref('stg_tpch__orders') }}

),

line_rollup as (

    select
        order_key,
        count(*) as line_count,
        sum(quantity) as total_quantity,
        sum(net_amount) as net_amount,
        sum(gross_margin_amount) as gross_margin_amount,
        count_if(is_on_time) as on_time_line_count,
        count_if(is_returned) as returned_line_count,
        max(receipt_date) as last_receipt_date,
        max(delay_days) as max_delay_days

    from order_lines
    group by 1

)

select
    orders.order_key,
    orders.customer_key,
    orders.order_date,
    orders.order_status,
    orders.order_priority,
    orders.order_priority_rank,

    line_rollup.line_count,
    line_rollup.total_quantity,
    line_rollup.net_amount,
    line_rollup.gross_margin_amount,
    line_rollup.on_time_line_count,
    line_rollup.returned_line_count,
    line_rollup.last_receipt_date,
    line_rollup.max_delay_days,

    datediff('day', orders.order_date, line_rollup.last_receipt_date) as order_cycle_days,
    line_rollup.on_time_line_count = line_rollup.line_count as is_otif

from orders
inner join line_rollup
    on orders.order_key = line_rollup.order_key
