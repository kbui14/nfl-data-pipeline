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
```

## Status
🚧 In progress. See [CHECKLIST.md](CHECKLIST.md).
