-- is_cargo: container, dry, bulk and tanker traffic. Ferries and ro-ro ships follow a timetable, so they are kept apart.
select
    a.vessel_type_code,
    coalesce(t.vessel_type, 'unknown') as vessel_type,
    coalesce(t.vessel_group, 'Other') as vessel_group,
    coalesce(t.vessel_group, 'Other') in ('Container', 'Dry and bulk cargo', 'Tanker') as is_cargo
from (select distinct coalesce(vessel_type_code, -1) as vessel_type_code from {{ ref('int_first_arrivals') }}) a
left join {{ ref('stg_vessel_types') }} t on a.vessel_type_code = t.vessel_type_code
