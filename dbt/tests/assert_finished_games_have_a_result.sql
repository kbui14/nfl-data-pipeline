-- Every finished game must have a winner or be a tie, and future games must have neither.
-- Returns the games that break the rule; passes when it returns 0 rows.

select game_id, home_score, away_score, winning_team, losing_team, is_tie
from {{ ref('dim_game') }}
where (is_finished and winning_team is null and not coalesce(is_tie, false))
   or (is_finished and winning_team = losing_team)
   or (not is_finished and (winning_team is not null or is_tie is not null))
