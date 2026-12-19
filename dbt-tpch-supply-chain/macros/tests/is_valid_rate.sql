{% test is_valid_rate(model, column_name) %}
{#- Generic test: a rate / share column must be between 0 and 1 (nulls allowed). -#}

select {{ column_name }}
from {{ model }}
where {{ column_name }} < 0
   or {{ column_name }} > 1

{% endtest %}
