select
    port_call_id,
    area_no,
    port_code,
    prev_port_code,
    vessel_name,
    imo,
    nationality,
    vessel_type_code,
    port_area_code,
    eta,
    eta_updated_at,
    ata
from {{ source('silver', 'port_call_areas') }}
