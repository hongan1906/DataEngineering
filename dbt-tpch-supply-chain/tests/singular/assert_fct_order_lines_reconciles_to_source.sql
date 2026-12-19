-- The fact table must contain every source order line and the same net amount.
-- Returns a row (= test fails) if line counts differ or net amount differs by more than 1 currency unit.
with source_totals as (

    select
        count(*) as line_count,
        sum({{ net_amount('l_extendedprice', 'l_discount') }}) as net_amount
    from {{ source('tpch', 'lineitem') }}

),

fact_totals as (

    select
        count(*) as line_count,
        sum(net_amount) as net_amount
    from {{ ref('fct_order_lines') }}

)

select
    source_totals.line_count as source_lines,
    fact_totals.line_count as fact_lines,
    source_totals.net_amount as source_net_amount,
    fact_totals.net_amount as fact_net_amount

from source_totals
cross join fact_totals
where
    source_totals.line_count != fact_totals.line_count
    or abs(source_totals.net_amount - fact_totals.net_amount) > 1
