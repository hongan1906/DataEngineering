with source as (

    select * from {{ source('tpch', 'orders') }}

),

renamed as (

    select
        o_orderkey as order_key,
        o_custkey as customer_key,
        o_orderstatus as order_status_code,
        case o_orderstatus
            when 'F' then 'fulfilled'
            when 'O' then 'open'
            when 'P' then 'partially_fulfilled'
        end as order_status,
        o_totalprice as order_total_price,
        o_orderdate as order_date,
        o_orderpriority as order_priority,
        -- '1-URGENT' -> 1 ... '5-LOW' -> 5
        try_to_number(left(o_orderpriority, 1)) as order_priority_rank,
        o_clerk as clerk,
        o_shippriority as ship_priority

    from source

)

select * from renamed
