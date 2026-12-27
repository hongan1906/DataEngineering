-- Every port with an arrival is here, also when the lookup does not know it.
select a.port_code, coalesce(p.port_name, a.port_code) as port_name, p.country
from (select distinct port_code from {{ ref('int_first_arrivals') }}) a
left join {{ ref('stg_ports') }} p on a.port_code = p.port_code
