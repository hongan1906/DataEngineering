-- Is an old estimate worse than a fresh one? eta_age = time between the last ETA update and the arrival.
with bucketed as (
    select
        *,
        case
            when eta_age_hours < 6 then 1 when eta_age_hours < 24 then 2
            when eta_age_hours < 72 then 3 when eta_age_hours < 168 then 4 else 5
        end as bucket_no
    from {{ ref('fct_port_arrivals') }}
    where is_measured
)

select
    v.vessel_group,
    v.is_cargo,
    b.bucket_no,
    case b.bucket_no when 1 then 'under 6 h' when 2 then '6-24 h' when 3 then '1-3 days' when 4 then '3-7 days' else 'over 7 days' end as eta_age,
    {{ delay_measures() }},
    median(abs(b.delay_minutes)) as median_abs_error_minutes
from bucketed b
join {{ ref('dim_vessel_type') }} v on b.vessel_type_code = v.vessel_type_code
group by v.vessel_group, v.is_cargo, b.bucket_no
