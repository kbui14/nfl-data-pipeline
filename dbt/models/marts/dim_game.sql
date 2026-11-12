-- Dimension: one row per game, including future games.
-- Adds the result of each game (winner, loser, tie) on top of stg_games.

with games as (
    select * from {{ ref('stg_games') }}
)

select
    game_id,
    season,
    week,
    game_type,
    is_regular_season,
    game_date,
    kickoff_time_et,

    home_team,
    away_team,
    home_team_code_at_time,
    away_team_code_at_time,
    home_score,
    away_score,
    is_finished,

    case
        when home_score > away_score then home_team
        when away_score > home_score then away_team
    end as winning_team,
    case
     when home_score > away_score then away_team
        when away_score > home_score then home_team
    end as losing_team,
    case when is_finished then home_score = away_score end as is_tie,

    abs(home_score - away_score) as margin,
    went_to_overtime,
    is_division_game,
    is_neutral_site,
    spread_line,
    total_line,
    home_coach,
    away_coach,
    home_qb_name,
    away_qb_name,
    stadium,
    roof,
    surface,
    temperature_f,
    wind_mph

from games
