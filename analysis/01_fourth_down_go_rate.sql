-- Question: Are NFL teams more aggressive on 4th down than they used to be?
-- "Went for it" = a pass or run on 4th down (instead of a punt or field goal).
--
-- Finding: for about 20 years, teams went for it on ~12% of 4th downs
-- (11.9% in 1999, 12.4% in 2015). Then it rose quickly: 14.8% in 2018,
-- 19.1% in 2020, 23.3% in 2025. That timing matches teams adopting
-- analytics, which showed that going for it is often worth more points.
--
-- Run it (from the project folder, in PowerShell):
--   Get-Content analysis\01_fourth_down_go_rate.sql | docker exec -i nfl-warehouse psql -U nfl -d nfl

select
    season,
    count(*) filter (where play_type in ('pass', 'run')) as went_for_it,
    count(*) as fourth_down_decisions,
    round(100.0 * count(*) filter (where play_type in ('pass', 'run')) / count(*), 1) as go_for_it_pct
from marts.fct_plays
where down = 4
  and season_type = 'REG'
  and play_type in ('pass', 'run', 'punt', 'field_goal')
group by season
order by season;
