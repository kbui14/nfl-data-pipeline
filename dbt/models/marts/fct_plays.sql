-- Fact: one row per play (the grain). ~1.3M rows.
-- Foreign keys point to the dimensions: game_id -> dim_game,
-- offense_team / defense_team -> dim_team, player ids -> dim_player.
-- Measures are the numbers you add up or average: yards, EPA, WPA.

with plays as (
    select * from {{ ref('stg_plays') }}
)

select
    -- keys
    play_key,
    game_id,
    play_id,
    offense_team,
    defense_team,
    passer_player_id,
    receiver_player_id,
    rusher_player_id,

    -- context (kept here so common queries don't need a join)
    season,
    season_type,
    week,
    quarter,
    down,
    yards_to_go,
    yards_from_endzone,
    game_seconds_remaining,
    score_differential,
    drive_number,

    -- what happened
    play_type,
    play_type in ('pass', 'run') as is_scrimmage_play,   -- excludes kicks, penalties, kneels
    description,
    is_pass,
    is_rush,
    is_shotgun,
    is_no_huddle,
    pass_length,
    pass_location,
    run_location,
    run_gap,
    is_first_down,
    is_touchdown,
    is_interception,
    is_fumble_lost,
    is_sack,
    is_penalty,
    is_third_down_converted,
    is_third_down_failed,
    is_fourth_down_converted,
    is_fourth_down_failed,
    is_success,

    -- measures
    yards_gained,
    air_yards,
    yards_after_catch,
    epa,
    wpa,
    cpoe,

    -- player names, for readable queries
    passer_player_name,
    receiver_player_name,
    rusher_player_name

from plays
