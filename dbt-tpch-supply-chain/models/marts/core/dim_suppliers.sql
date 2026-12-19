with suppliers as (

    select * from {{ ref('stg_tpch__suppliers') }}

),

geography as (

    select * from {{ ref('int_geography') }}

),

part_suppliers as (

    select * from {{ ref('stg_tpch__part_suppliers') }}

),

catalogue as (

    select
        supplier_key,
        count(*) as parts_supplied,
        sum(available_qty) as total_available_qty,
        avg(unit_supply_cost) as avg_unit_supply_cost

    from part_suppliers
    group by 1

)

select
    suppliers.supplier_key,
    suppliers.supplier_name,
    geography.nation_name as supplier_nation,
    geography.region_name as supplier_region,
    suppliers.account_balance,
    coalesce(catalogue.parts_supplied, 0) as parts_supplied,
    coalesce(catalogue.total_available_qty, 0) as total_available_qty,
    round(catalogue.avg_unit_supply_cost, 2) as avg_unit_supply_cost

from suppliers
left join geography
    on suppliers.nation_key = geography.nation_key
left join catalogue
    on suppliers.supplier_key = catalogue.supplier_key
