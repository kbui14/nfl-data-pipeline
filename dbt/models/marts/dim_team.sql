-- Dimension: one row per current NFL franchise (32 rows).
-- Every team column in the marts uses these codes, so they all join here.

select
    team_abbr,
    team_name,
    team_nickname,
    conference,
    division,
    primary_color
from {{ ref('teams') }}
