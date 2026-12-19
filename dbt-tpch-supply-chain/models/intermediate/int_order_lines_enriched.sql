-- One row per order line, with order header, supply cost and the delivery
-- measures every supply chain mart is built from.
with order_lines as (

    select * from {{ ref('stg_tpch__order_lines') }}

),

orders as (

    select * from {{ ref('stg_tpch__orders') }}

),

part_suppliers as (

    select * from {{ ref('stg_tpch__part_suppliers') }}

),

ship_modes as (

    select * from {{ ref('ship_mode_categories') }}

),

joined as (

    select
        order_lines.order_line_id,
        order_lines.order_key,
        order_lines.line_number,
        orders.customer_key,
        order_lines.supplier_key,
        order_lines.part_key,

        orders.order_date,
        order_lines.ship_date,
        order_lines.commit_date,
        order_lines.receipt_date,

        orders.order_priority,
        orders.order_priority_rank,
        order_lines.ship_mode,
        ship_modes.transport_category,
        ship_modes.is_expedited,
        order_lines.ship_instruction,
        order_lines.return_flag,
        order_lines.line_status,

        order_lines.quantity,
        order_lines.gross_amount,
        order_lines.discount_rate,
        order_lines.tax_rate,
        part_suppliers.unit_supply_cost

    from order_lines
    inner join orders
        on order_lines.order_key = orders.order_key
    left join part_suppliers
        on
            order_lines.part_key = part_suppliers.part_key
            and order_lines.supplier_key = part_suppliers.supplier_key
    left join ship_modes
        on order_lines.ship_mode = ship_modes.ship_mode

),

final as (

    select
        *,

        -- money
        {{ net_amount('gross_amount', 'discount_rate') }} as net_amount,
        quantity * unit_supply_cost as supply_cost_amount,
        {{ net_amount('gross_amount', 'discount_rate') }}
        - quantity * unit_supply_cost as gross_margin_amount,

        -- lead times (days)
        datediff('day', order_date, ship_date) as order_to_ship_days,
        datediff('day', ship_date, receipt_date) as transit_days,
        datediff('day', order_date, receipt_date) as order_to_receipt_days,
        -- positive = arrived after the promised date
        datediff('day', commit_date, receipt_date) as delay_days,

        -- flags
        receipt_date <= commit_date as is_on_time,
        return_flag = 'R' as is_returned

    from joined

)

select * from final
