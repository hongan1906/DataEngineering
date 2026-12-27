select port_code, max(port_name) as port_name, max(country) as country
from {{ source('silver', 'ports') }}
group by port_code
