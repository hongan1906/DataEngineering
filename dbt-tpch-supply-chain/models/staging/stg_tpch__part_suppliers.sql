-- One row per part x supplier: the supplier's unit cost and stock on hand for that part.
with source as (

    select * from {{ source('tpch', 'partsupp') }}

),

renamed as (

    select
        {{ dbt_utils.generate_surrogate_key(['ps_partkey', 'ps_suppkey']) }} as part_supplier_id,
        ps_partkey as part_key,
        ps_suppkey as supplier_key,
        ps_availqty as available_qty,
        ps_supplycost as unit_supply_cost

    from source

)

select * from renamed
