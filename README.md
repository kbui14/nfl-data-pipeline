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
docker compose up -d                              # start the warehouse
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
copy .env.example .env
.venv\Scripts\python -m ingest.load_schedules     # load all NFL games
.venv\Scripts\python -m ingest.load_pbp           # backfill play-by-play, 1999-present
.venv\Scripts\python -m ingest.load_rosters       # backfill weekly rosters, 2002-present
cd dbt
..\.venv\Scripts\dbt build                      # build staging models and run all tests
```

## Known data gaps
- Play-by-play is missing for 3 finished games in the source: `1999_01_BAL_STL`, `2000_03_SD_KC`, `2000_06_BUF_MIA`.
- Weekly rosters start in 2002, so player team history doesn't cover 1999-2001.

## Status
🚧 In progress. See [CHECKLIST.md](CHECKLIST.md).
