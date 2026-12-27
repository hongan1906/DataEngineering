with arrivals as (
    select
        *,
        {{ dbt.datediff('eta', 'ata', 'minute') }} as delay_minutes,
        {{ dbt.datediff('eta_updated_at', 'ata', 'minute') }} / 60.0 as eta_age_hours
    from {{ ref('int_first_arrivals') }}
),

classified as (
    select
        *,
        case
            when eta is null or eta_updated_at is null then 'no estimate'
            when eta_updated_at > ata then 'estimate changed after arrival'
            when abs(delay_minutes) > {{ var('outlier_hours') }} * 60 then 'outlier'
            else 'measured'
        end as delay_status
    from arrivals
)

select
    port_call_id,
    port_code,
    prev_port_code,
    coalesce(vessel_type_code, -1) as vessel_type_code,
    vessel_name,
    imo,
    nationality,
    eta,
    eta_updated_at,
    ata,
    cast({{ dbt.date_trunc('month', 'ata') }} as date) as arrival_month,
    delay_minutes,
    eta_age_hours,
    delay_status,
    delay_status = 'measured' as is_measured,
    delay_status = 'measured' and delay_minutes > {{ var('late_after_minutes') }} as is_late,
    delay_status = 'measured' and delay_minutes = 0 as is_exact_match
from classified
