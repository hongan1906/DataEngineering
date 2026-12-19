-- Ad-hoc question (compiled with `dbt compile`, not built):
-- Which supplier regions supply the most parts with medium or high supply risk?
select
    suppliers.supplier_region,
    risk.supply_risk_level,
    count(distinct risk.part_key) as parts

from {{ ref('mart_part_supply_risk') }} as risk
inner join {{ ref('stg_tpch__part_suppliers') }} as part_suppliers
    on risk.part_key = part_suppliers.part_key
inner join {{ ref('dim_suppliers') }} as suppliers
    on part_suppliers.supplier_key = suppliers.supplier_key
where risk.supply_risk_level in ('medium', 'high')
group by 1, 2
order by parts desc
