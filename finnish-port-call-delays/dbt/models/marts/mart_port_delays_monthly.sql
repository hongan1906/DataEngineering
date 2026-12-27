select f.port_code, p.port_name, f.arrival_month, {{ delay_measures() }}
from {{ ref('fct_port_arrivals') }} f
join {{ ref('dim_port') }} p on f.port_code = p.port_code
group by f.port_code, p.port_name, f.arrival_month
