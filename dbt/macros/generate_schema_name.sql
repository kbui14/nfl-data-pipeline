{#
  By default dbt names schemas "<profile schema>_<custom schema>", e.g. analytics_staging.
  This override uses the custom name as-is, so models land in "staging" and "marts".
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ custom_schema_name if custom_schema_name else target.schema }}
{%- endmacro %}
