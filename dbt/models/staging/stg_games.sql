-- Staging model: one row per game. Same grain as raw.games, just cleaner:
-- consistent names, real dates and booleans, and only the columns we use.
-- Staging models rename and retype. They don't filter or aggregate.

with source as (
    select * from {{ source('nfl_raw', 'games') }}
)

select
    game_id,
    season,
    week,
    game_type,                                -- REG, WC, DIV, CON, SB
    game_type = 'REG' as is_regular_season,
    gameday::date as game_date,               -- raw stores it as text
    gametime as kickoff_time_et,

    {{ current_team_code('home_team') }} as home_team,    -- current franchise code (OAK -> LV)
    {{ current_team_code('away_team') }} as away_team,
    home_team as home_team_code_at_time,                 -- the code used that season
    away_team as away_team_code_at_time,
    home_score,
    away_score,
    home_score is not null as is_finished,    -- future games have no score yet
    overtime = 1 as went_to_overtime,
    div_game = 1 as is_division_game,
    location = 'Neutral' as is_neutral_site,

    spread_line,
    total_line,

    home_coach,
    away_coach,
    home_qb_name,
    away_qb_name,
    stadium,
    roof,
    surface,
    temp as temperature_f,
    wind as wind_mph

from source
