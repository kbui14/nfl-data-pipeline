-- Does home-field advantage still exist (home win % by season, dim_game)

select
    season,
    count(*) as games,
    count(*) filter (where winning_team = home_team) as home_wins,
    round(100.0 * count(*) filter (where winning_team = home_team) / count(*), 1) as home_win_pct,
    round(avg(home_score - away_score), 2) as avg_home_margin
from marts.dim_game
where is_finished
  and game_type = 'REG'
  and not is_neutral_site
group by season
order by season;