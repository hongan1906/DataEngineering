-- A ship can visit several areas of the same port. The port arrival is the first one.
select *
from (
    select *, row_number() over (partition by port_call_id order by ata, area_no) as arrival_no
    from {{ ref('stg_port_call_areas') }}
    where ata is not null
) numbered
where arrival_no = 1
