-- No arrival may get lost or be counted twice between Silver and the marts.
with source_count as (
    select count(distinct port_call_id) as n from {{ source('silver', 'port_call_areas') }} where ata is not null
),
fact_count as (select count(*) as n from {{ ref('fct_port_arrivals') }}),
mart_count as (select sum(arrivals) as n from {{ ref('mart_port_delays_monthly') }})
select s.n as source_n, f.n as fact_n, m.n as mart_n
from source_count s cross join fact_count f cross join mart_count m
where s.n <> f.n or s.n <> m.n
