-- Is it getting worse? Each month next to the same month a year before, so winter is compared with winter.
with monthly as (
    select v.vessel_group, f.arrival_month, {{ delay_measures() }}
    from {{ ref('fct_port_arrivals') }} f
    join {{ ref('dim_vessel_type') }} v on f.vessel_type_code = v.vessel_type_code
    group by v.vessel_group, f.arrival_month

    union all

    select 'All vessels' as vessel_group, arrival_month, {{ delay_measures() }}
    from {{ ref('fct_port_arrivals') }}
    group by arrival_month

    union all

    select 'Cargo ships' as vessel_group, f.arrival_month, {{ delay_measures() }}
    from {{ ref('fct_port_arrivals') }} f
    join {{ ref('dim_vessel_type') }} v on f.vessel_type_code = v.vessel_type_code
    where v.is_cargo
    group by f.arrival_month
)

select
    m.*,
    y.late_rate_pct as late_rate_pct_year_before,
    round(m.late_rate_pct - y.late_rate_pct, 1) as change_in_points
from monthly m
left join monthly y
    on m.vessel_group = y.vessel_group
    and y.arrival_month = cast({{ dbt.dateadd('year', -1, 'm.arrival_month') }} as date)
