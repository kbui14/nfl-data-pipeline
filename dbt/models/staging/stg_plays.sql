-- Staging model: one row per play.
-- nflverse stores yes/no flags as 1.0/0.0 decimals and counts as decimals.
-- Here they become booleans and integers, so downstream SQL reads naturally:
-- "where is_touchdown" instead of "where touchdown = 1.0".

with source as (
    select * from {{ source('nfl_raw', 'plays') }}
)

select
    -- keys
    game_id || '_' || play_id as play_key,    -- one column to test for uniqueness
    game_id,
    play_id,

    -- when and who
    season,
    season_type,
    week,
    game_date::date as game_date,
    {{ current_team_code('home_team') }} as home_team,
    {{ current_team_code('away_team') }} as away_team,
    {{ current_team_code('posteam') }} as offense_team,   -- some plays have '' here; becomes null
    {{ current_team_code('defteam') }} as defense_team,

    -- situation
    qtr::int as quarter,
    down::int as down,
    ydstogo::int as yards_to_go,
    yardline_100::int as yards_from_endzone,
    game_seconds_remaining::int as game_seconds_remaining,
    posteam_score::int as offense_score,
    defteam_score::int as defense_score,
    score_differential::int as score_differential,
    drive::int as drive_number,

    -- what happened
    nullif(play_type, '') as play_type,       -- 27 plays have '' instead of null
    "desc" as description,                    -- "desc" is a SQL keyword, so it needs quotes
    yards_gained::int as yards_gained,
    pass = 1 as is_pass,
    rush = 1 as is_rush,
    shotgun = 1 as is_shotgun,
    no_huddle = 1 as is_no_huddle,
    qb_dropback = 1 as is_qb_dropback,
    pass_length,
    pass_location,
    air_yards::int as air_yards,
    yards_after_catch::int as yards_after_catch,
    run_location,
    run_gap,
    first_down = 1 as is_first_down,
    touchdown = 1 as is_touchdown,
    interception = 1 as is_interception,
    fumble_lost = 1 as is_fumble_lost,
    sack = 1 as is_sack,
    penalty = 1 as is_penalty,
    third_down_converted = 1 as is_third_down_converted,
    third_down_failed = 1 as is_third_down_failed,
    fourth_down_converted = 1 as is_fourth_down_converted,
    fourth_down_failed = 1 as is_fourth_down_failed,

    -- advanced stats
    epa,
    wpa,
    success = 1 as is_success,
    cpoe,

    -- players
    passer_player_id,
    passer_player_name,
    receiver_player_id,
    receiver_player_name,
    rusher_player_id,
    rusher_player_name,

    -- conditions
    roof,
    temp as temperature_f,
    wind as wind_mph

from source
