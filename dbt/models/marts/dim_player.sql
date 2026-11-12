-- Dimension (SCD Type 2): one row per player per team stint.
-- A player who went NYJ -> NE -> NYJ gets 3 rows, each with when it started
-- and when it ended. That history is what "slowly changing dimension type 2" means.
--
-- Built with the "gaps and islands" technique. See lesson 06 for a walkthrough.

with roster_weeks as (
    select
        player_id,
        player_name,
        position,
        team,
        season * 100 + week as season_week    -- 2026 week 9 -> 202609, sorts correctly
    from {{ ref('stg_rosters_weekly') }}
),

-- Step 1: number each player's weeks twice: once overall, once within each team.
-- While a player stays on one team, both numbers go up together, so their
-- difference stays the same. When the player changes teams, the difference jumps.
-- Each distinct (team, difference) pair is one "island" = one stint.
numbered as (
    select
        *,
        row_number() over (partition by player_id order by season_week)
          - row_number() over (partition by player_id, team order by season_week) as island_id
    from roster_weeks
),

-- Step 2: collapse each island into one row.
stints as (
    select
        player_id,
        team,
        min(season_week) as start_season_week,
        max(season_week) as last_season_week,
        count(*) as weeks_on_roster
    from numbered
    group by player_id, team, island_id
),

-- Step 3: the player's most recent name and position.
latest_info as (
    select distinct on (player_id)
        player_id,
        player_name,
        position
    from roster_weeks
    order by player_id, season_week desc
)

select
    s.player_id || '-' || s.start_season_week as player_stint_key,
    s.player_id,
    i.player_name,
    i.position,
    s.team,
    s.start_season_week / 100 as start_season,
    s.start_season_week % 100 as start_week,
    s.last_season_week / 100 as end_season,
    s.last_season_week % 100 as end_week,
    s.weeks_on_roster,
    -- the most recent stint has no stint after it
    lead(s.start_season_week) over (partition by s.player_id order by s.start_season_week) is null
        as is_latest_stint

from stints as s
join latest_info as i using (player_id)
