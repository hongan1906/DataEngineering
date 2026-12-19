{{
    config(
        materialized='incremental',
        unique_key='order_line_id',
        incremental_strategy='merge',
        on_schema_change='append_new_columns',
        cluster_by=['ship_date']
    )
}}

-- Grain: one row per order line.
-- Incremental: after the first full build, only lines shipped in the last
-- `incremental_lookback_days` before the newest ship date already loaded are
-- re-processed and MERGEd on order_line_id (late-arriving receipts update in place).

with order_lines as (

    select * from {{ ref('int_order_lines_enriched') }}

    {% if is_incremental() %}
        where ship_date >= (
            select dateadd('day', -{{ var('incremental_lookback_days') }}, max(ship_date))
            from {{ this }}
        )
    {% endif %}

)

select
    order_line_id,
    order_key,
    line_number,
    customer_key,
    supplier_key,
    part_key,

    order_date,
    ship_date,
    commit_date,
    receipt_date,

    order_priority,
    order_priority_rank,
    ship_mode,
    transport_category,
    is_expedited,
    return_flag,
    line_status,

    quantity,
    gross_amount,
    discount_rate,
    tax_rate,
    unit_supply_cost,
    net_amount,
    supply_cost_amount,
    gross_margin_amount,

    order_to_ship_days,
    transit_days,
    order_to_receipt_days,
    delay_days,
    is_on_time,
    is_returned,

    {{ dbt.current_timestamp() }} as dbt_loaded_at

from order_lines
