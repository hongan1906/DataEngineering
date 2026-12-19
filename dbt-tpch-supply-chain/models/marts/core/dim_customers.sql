with customers as (

    select * from {{ ref('stg_tpch__customers') }}

),

geography as (

    select * from {{ ref('int_geography') }}

)

select
    customers.customer_key,
    customers.customer_name,
    customers.market_segment,
    geography.nation_name as customer_nation,
    geography.region_name as customer_region,
    customers.account_balance

from customers
left join geography
    on customers.nation_key = geography.nation_key
