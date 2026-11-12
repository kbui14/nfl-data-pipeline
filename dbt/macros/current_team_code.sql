{#
  Converts any team code to the franchise's current code, so every table
  joins to dim_team the same way. For example, OAK (games) and LV (plays) are
  both the Raiders; HST (rosters) and HOU (games) are both the Texans.
  The mapping lives in dbt_project.yml (var: team_code_aliases).

  Usage:  {{ current_team_code('home_team') }} as home_team
  Empty strings become null.
#}
{% macro current_team_code(column) -%}
    case nullif({{ column }}, '')
        {%- for old_code, current_code in var('team_code_aliases').items() %}
        when '{{ old_code }}' then '{{ current_code }}'
        {%- endfor %}
        else nullif({{ column }}, '')
    end
{%- endmacro %}
