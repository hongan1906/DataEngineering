select
    vessel_type_code,
    vessel_type,
    case
        when vessel_type_code in (10, 20, 30) then 'Passenger and ferry'
        when vessel_type_code in (40, 44) then 'Ro-ro and car carrier'
        when vessel_type_code = 50 then 'Container'
        when vessel_type_code in (60, 70) then 'Dry and bulk cargo'
        when vessel_type_code in (80, 81, 82, 83) then 'Tanker'
        else 'Other'
    end as vessel_group
from {{ source('silver', 'vessel_types') }}
