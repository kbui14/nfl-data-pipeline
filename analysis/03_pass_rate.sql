-- Do teams pass more than they used to (pass rate by season, fct_plays)?

select
    season,
    round(100.0 * count(*) filter (where is_pass) / count(*), 1) as pass_pct_all,
    round(100.0 * count(*) filter (where is_pass and down in (1, 2) and quarter <= 3 and score_differential between -7 and 7)
          / nullif(count(*) filter (where down in (1, 2) and quarter <= 3 and score_differential between -7 and 7), 0), 1)
          as pass_pct_neutral_early_downs
from marts.fct_plays
where is_scrimmage_play
  and season_type = 'REG'
group by season
order by season;