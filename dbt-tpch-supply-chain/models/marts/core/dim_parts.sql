with parts as (

    select * from {{ ref('stg_tpch__parts') }}

),

part_suppliers as (

    select * from {{ ref('stg_tpch__part_suppliers') }}

),

sourcing as (

    select
        part_key,
        count(*) as supplier_count,
        sum(available_qty) as total_available_qty,
        min(unit_supply_cost) as min_unit_supply_cost,
        max(unit_supply_cost) as max_unit_supply_cost,
        avg(unit_supply_cost) as avg_unit_supply_cost

    from part_suppliers
    group by 1

)

select
    parts.part_key,
    parts.part_name,
    parts.manufacturer,
    parts.brand,
    parts.part_type,
    parts.part_size,
    parts.container,
    parts.retail_price,
    coalesce(sourcing.supplier_count, 0) as supplier_count,
    coalesce(sourcing.total_available_qty, 0) as total_available_qty,
    sourcing.min_unit_supply_cost,
    sourcing.max_unit_supply_cost,
    round(sourcing.avg_unit_supply_cost, 2) as avg_unit_supply_cost,
    -- how much more the most expensive approved supplier charges than the cheapest
    {{ safe_ratio('sourcing.max_unit_supply_cost - sourcing.min_unit_supply_cost',
                  'sourcing.min_unit_supply_cost') }} as supplier_cost_spread_pct

from parts
left join sourcing
    on parts.part_key = sourcing.part_key
