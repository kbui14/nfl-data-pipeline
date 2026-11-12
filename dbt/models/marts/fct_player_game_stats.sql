-- Fact: one row per player per game, with passing, rushing and receiving totals.
-- Built from fct_plays (pass and run plays only). Totals are close to official
-- box scores but not exact: we don't load every stat column nflverse has
-- (e.g. two-point attempts are counted as normal plays).
--
-- Pattern: each role (passer, rusher, receiver) is its own CTE with the SAME
-- columns, zeros for the stats that don't apply. UNION ALL stacks them, and the
-- final GROUP BY adds them up, so a QB who also runs gets one row.

with plays as (
    select * from {{ ref('fct_plays') }}
    where is_scrimmage_play
),

passing as (
    select
        game_id, season, week,
        passer_player_id as player_id,
        max(passer_player_name) as player_name,
        max(offense_team) as team,
        count(*) filter (where not is_sack) as pass_attempts,
        coalesce(sum(yards_gained) filter (where not is_sack), 0) as passing_yards,
        count(*) filter (where is_touchdown and not is_interception and not is_fumble_lost) as passing_tds,
        count(*) filter (where is_interception) as interceptions,
        count(*) filter (where is_sack) as sacks,
        coalesce(sum(epa), 0) as passing_epa,
        0 as carries, 0 as rushing_yards, 0 as rushing_tds, 0.0 as rushing_epa,
        0 as targets, 0 as receiving_yards, 0 as receiving_tds, 0.0 as receiving_epa
    from plays
    where passer_player_id is not null
    group by game_id, season, week, passer_player_id
),

-- TODO(Kevin): write the rushing CTE, following the passing CTE above.
--   Rows: plays where rusher_player_id is not null
--   Fill in: carries (count), rushing_yards, rushing_tds (touchdown and no fumble lost), rushing_epa
--   Put 0 in every passing and receiving column, in the SAME order as passing.
-- (Until then, this placeholder returns no rows with the right columns.)
rushing as (
    select
        game_id, season, week,
        rusher_player_id as player_id,
        max(rusher_player_name) as player_name,
        max(offense_team) as team,
        0 as pass_attempts, 0 as passing_yards, 0 as passing_tds, 0 as interceptions, 0 as sacks, 0.0 as passing_epa,
        count(*) as carries,
        coalesce(sum(yards_gained), 0) as rushing_yards,
        count(*) filter (where is_touchdown and not is_fumble_lost) as rushing_tds,
        coalesce(sum(epa), 0) as rushing_epa,
        0 as targets, 0 as receiving_yards, 0 as receiving_tds, 0.0 as receiving_epa
    from plays
    where rusher_player_id is not null
    group by game_id, season, week, rusher_player_id
),

-- TODO(Kevin): write the receiving CTE the same way.
--   Rows: plays where receiver_player_id is not null
--   Fill in: targets (count), receiving_yards, receiving_tds, receiving_epa
receiving as (
    select
        game_id, season, week,
        receiver_player_id as player_id,
        max(receiver_player_name) as player_name,
        max(offense_team) as team,
        0 as pass_attempts, 0 as passing_yards, 0 as passing_tds, 0 as interceptions, 0 as sacks, 0.0 as passing_epa,
        0 as carries, 0 as rushing_yards, 0 as rushing_tds, 0.0 as rushing_epa,
        count(*) as targets,
        coalesce(sum(yards_gained), 0) as receiving_yards,
        count(*) filter (where is_touchdown and not is_fumble_lost) as receiving_tds,
        coalesce(sum(epa), 0) as receiving_epa
    from plays
    where receiver_player_id is not null
    group by game_id, season, week, receiver_player_id
),

all_roles as (
    select * from passing
    union all
    select * from rushing
    union all
    select * from receiving
)

select
    game_id || '-' || player_id as player_game_key,
    game_id,
    season,
    week,
    player_id,
    max(player_name) as player_name,
    max(team) as team,
    sum(pass_attempts) as pass_attempts,
    sum(passing_yards) as passing_yards,
    sum(passing_tds) as passing_tds,
    sum(interceptions) as interceptions,
    sum(sacks) as sacks,
    round(sum(passing_epa)::numeric, 2) as passing_epa,
    sum(carries) as carries,
    sum(rushing_yards) as rushing_yards,
    sum(rushing_tds) as rushing_tds,
    round(sum(rushing_epa)::numeric, 2) as rushing_epa,
    sum(targets) as targets,
    sum(receiving_yards) as receiving_yards,
    sum(receiving_tds) as receiving_tds,
    round(sum(receiving_epa)::numeric, 2) as receiving_epa,
    round((sum(passing_epa) + sum(rushing_epa) + sum(receiving_epa))::numeric, 2) as total_epa

from all_roles
group by game_id, season, week, player_id
