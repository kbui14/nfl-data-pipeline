-- Staging model: one row per player per week.
-- raw.rosters_weekly breaks that rule in two ways (see lesson 05):
--   1. ~150 rows have no player ID (gsis_id is null)
--   2. ~16,000 player-weeks appear more than once, e.g. a player listed as
--      both ACT (active) and TRC (transaction) in the same week
-- This model removes both, so the tests in _staging.yml pass.

with source as (
    select * from {{ source('nfl_raw', 'rosters_weekly') }}
),

ranked as (
    select
        *,
        row_number() over (
            partition by season, week, gsis_id
            order by
                case when status = 'ACT' then 0 else 1 end,
                status,
                team
        ) as row_num
    from source
    where gsis_id is not null
),

deduped as (
    select * from ranked
    where row_num = 1
)

select
    season || '-' || week || '-' || gsis_id as roster_key,    -- one row per player-week
    season,
    week,
    game_type,
    {{ current_team_code('team') }} as team,             -- HST -> HOU, SL -> LA, ...
    gsis_id as player_id,
    full_name as player_name,
    position,
    depth_chart_position,
    jersey_number,
    status,
    status = 'ACT' as is_active,
    birth_date,
    height as height_inches,
    weight as weight_lbs,
    college,
    years_exp,
    entry_year,
    rookie_year,
    draft_club,
    draft_number

from deduped
