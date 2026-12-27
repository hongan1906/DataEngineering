select f.port_code, p.port_name, v.vessel_group, v.is_cargo, f.arrival_month, {{ delay_measures() }}
from {{ ref('fct_port_arrivals') }} f
join {{ ref('dim_port') }} p on f.port_code = p.port_code
join {{ ref('dim_vessel_type') }} v on f.vessel_type_code = v.vessel_type_code
group by f.port_code, p.port_name, v.vessel_group, v.is_cargo, f.arrival_month
