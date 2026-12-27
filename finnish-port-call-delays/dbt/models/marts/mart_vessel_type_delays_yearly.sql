select v.vessel_group, v.vessel_type, cast(extract(year from f.arrival_month) as int) as arrival_year, {{ delay_measures() }}
from {{ ref('fct_port_arrivals') }} f
join {{ ref('dim_vessel_type') }} v on f.vessel_type_code = v.vessel_type_code
group by v.vessel_group, v.vessel_type, cast(extract(year from f.arrival_month) as int)
