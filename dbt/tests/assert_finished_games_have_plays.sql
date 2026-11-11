-- Reconciliation test: every finished game should have play-by-play.
-- Returns the games that don't. The test passes when this returns 0 rows.
-- Known source gaps are listed in dbt_project.yml (var: known_missing_pbp_games),
-- so this only fails on NEW gaps, the ones someone needs to look at.

select g.game_id, g.season, g.week
from {{ ref('stg_games') }} as g
left join (select distinct game_id from {{ ref('stg_plays') }}) as p
    on g.game_id = p.game_id
where g.is_finished
  and p.game_id is null
  and g.game_id not in (
      {%- for game in var('known_missing_pbp_games') %}
      '{{ game }}'{{ "," if not loop.last }}
      {%- endfor %}
  )
