{% macro late_rate() %}
round(100.0 * sum(case when is_late then 1 else 0 end) / nullif(sum(case when is_measured then 1 else 0 end), 0), 1)
{% endmacro %}

{% macro delay_measures() %}
    count(*) as arrivals,
    sum(case when is_measured then 1 else 0 end) as measured_arrivals,
    sum(case when is_late then 1 else 0 end) as late_arrivals,
    {{ late_rate() }} as late_rate_pct,
    median(case when is_measured then delay_minutes end) as median_delay_minutes
{% endmacro %}
