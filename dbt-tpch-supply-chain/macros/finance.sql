{% macro net_amount(gross_amount, discount_rate) -%}
    {#- Amount after discount, before tax. One definition used by every model. -#}
    ({{ gross_amount }} * (1 - {{ discount_rate }}))
{%- endmacro %}


{% macro safe_ratio(numerator, denominator, scale=4) -%}
    {#- Ratio that returns null instead of failing when the denominator is 0. -#}
    round({{ numerator }} / nullif({{ denominator }}, 0), {{ scale }})
{%- endmacro %}
