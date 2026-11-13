# NFL Data Pipeline

An end-to-end ELT pipeline that loads 25+ seasons of NFL data into a PostgreSQL warehouse, models it with dbt, and runs it weekly with Airflow.

**Stack:** Python · PostgreSQL · dbt · Apache Airflow · Docker
**Data:** [nflverse](https://github.com/nflverse): schedules, play-by-play, rosters (1999–present)

```
nflverse ──▶ Python (extract + idempotent load) ──▶ Postgres raw ──▶ dbt (staging → marts) ──▶ analytics
                         ▲                                                     ▲
                         └──────────────── Airflow (weekly) ───────────────────┘
```

## Quick start
```powershell
docker compose up -d --build                      # start the warehouse + Airflow (UI: http://localhost:8081)
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
copy .env.example .env
.venv\Scripts\python -m ingest.load_schedules     # load all NFL games
.venv\Scripts\python -m ingest.load_pbp           # backfill play-by-play, 1999-present
.venv\Scripts\python -m ingest.load_rosters       # backfill weekly rosters, 2002-present
cd dbt
..\.venv\Scripts\dbt seed                       # load reference data (teams)
..\.venv\Scripts\dbt build                      # build staging + marts and run all tests
```

After the first load, Airflow's `nfl_weekly` DAG keeps it current: every Tuesday it loads the current season (plays and rosters in parallel, after games) and runs `dbt build`. Backfill a past period with:
```powershell
docker exec nfl-airflow airflow backfill create --dag-id nfl_weekly --from-date 2025-12-01 --to-date 2025-12-08
```

## Data model
Star schema in the `marts` schema:

| Table | Grain |
|---|---|
| `fct_plays` | One row per play (~1.3M) |
| `fct_player_game_stats` | One row per player per game |
| `dim_game` | One row per game, with result |
| `dim_team` | One row per franchise (conformed across sources) |
| `dim_player` | One row per player per team stint (SCD Type 2) |

## Known data gaps
- Play-by-play is missing for 3 finished games in the source: `1999_01_BAL_STL`, `2000_03_SD_KC`, `2000_06_BUF_MIA`.
- Weekly rosters start in 2002, so player team history doesn't cover 1999-2001.
- Sources use different codes for the same franchise (e.g. `OAK`/`LV`, `STL`/`SL`/`LA`, `HST`/`HOU`). All marts use the current franchise code; the mapping is in `dbt/dbt_project.yml`.
- `fct_player_game_stats` is an approximate box score (e.g. two-point attempts count as normal plays).

## Status
🚧 In progress. See [CHECKLIST.md](CHECKLIST.md).

![alt text](image.png)