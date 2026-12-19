{% docs is_on_time %}
`true` when the line arrived on or before the date the supplier committed to
(`receipt_date <= commit_date`). This is the line-level **on-time delivery (OTD)** definition used in every mart.
{% enddocs %}

{% docs delay_days %}
`receipt_date - commit_date` in days. Negative or zero = on time, positive = days late.
{% enddocs %}

{% docs otif %}
**On-time in-full (OTIF)** at order level: every line of the order arrived on or before its commit date.
TPC-H has no shortage or partial-quantity data, so "in full" is approximated by "all lines on time" –
in a real ERP this would also compare delivered quantity with ordered quantity.
{% enddocs %}

{% docs months_of_coverage %}
Stock across all suppliers of the part divided by the part's average monthly demand
over the last 12 months of data. A low value means the part could run out if demand continues.
{% enddocs %}
