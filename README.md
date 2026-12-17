# NFL Data Pipeline

[![CI](https://github.com/kbui14/nfl-data-pipeline/actions/workflows/ci.yml/badge.svg)](https://github.com/kbui14/nfl-data-pipeline/actions/workflows/ci.yml)

An end-to-end ELT pipeline that loads **28 seasons of NFL data (1999–2026)** into a PostgreSQL warehouse, models it into a tested star schema with dbt, and refreshes itself every week with Airflow.

**Stack:** Python · PostgreSQL · dbt · Apache Airflow · Docker · GitHub Actions
**Data:** [nflverse](https://github.com/nflverse): schedules, play-by-play and weekly rosters

| | |
|---|---|
| Plays loaded | **1.3M** (1999–2026) |
| Roster rows | **930K** weekly rows (2002–2026) |
| Automated data checks | **30** dbt tests, run on every build |
| Weekly refresh | **~30 seconds** end to end |

---

## Architecture

```mermaid
flowchart LR
    A[nflverse<br/>GitHub releases] -->|Python loaders<br/>idempotent| B[(Postgres<br/>raw)]
    B -->|dbt| C[(staging<br/>views)]
    C -->|dbt| D[(marts<br/>star schema)]
    E[Airflow<br/>weekly DAG] -.orchestrates.-> A
    E -.orchestrates.-> C
```

**Weekly DAG** (Tuesdays, 10:00 UTC):

```
                   ┌─▶ load_pbp ─────┐
load_schedules ────┤                 ├──▶ dbt_build (30 tests)
                   └─▶ load_rosters ─┘
```

Everything runs locally in Docker: the warehouse, Airflow, and Airflow's own metadata database.

---

## Data model

Star schema in the `marts` schema:

| Table | Grain | Rows |
|---|---|---|
| `fct_plays` | One row per play | 1.3M |
| `fct_player_game_stats` | One row per player per game | 142K |
| `dim_game` | One row per game, with result | 7.5K |
| `dim_team` | One row per franchise (conformed across sources) | 32 |
| `dim_player` | One row per player per team stint (SCD Type 2) | 35K |

![dbt lineage graph](docs/images/lineage.png)

---

## Design decisions

| Decision | Why |
|---|---|
| **ELT: land raw data unchanged, transform in dbt** | Raw stays a faithful record of the source; transformations can be fixed and re-run without re-downloading. |
| **Two idempotent load strategies** | Plays and games have clean keys, so they **upsert** (`INSERT ... ON CONFLICT`). Rosters have null IDs and duplicates, so each season is **deleted and reloaded in one transaction**. Re-running any load never creates duplicates. |
| **Season-sized chunks, one transaction each** | The 28-season backfill is resumable after a failure, and memory stays flat. |
| **Pinned column types** | The source changes types between seasons (e.g. `height`); pinning them means load order can't break the schema. |
| **Conformed team dimension** | The sources use different codes for the same franchise (`OAK`/`LV`, `STL`/`SL`/`LA`, `HST`/`HOU`). A macro maps them all to one code, and `relationships` tests enforce it on every mart. |
| **SCD Type 2 player history with gaps-and-islands SQL** | 25 years of weekly rosters already contain the history, so it's rebuilt from data instead of a snapshot that would only start today. |
| **Retries on loads, none on dbt** | A failed download is usually a blip; a failed dbt test means bad data, and retrying won't fix it. If a load fails for good, dbt is skipped and the marts keep last week's correct data. |

## Data quality

- **Generic tests:** `unique`, `not_null`, `accepted_values` and `relationships` across staging and marts
- **Reconciliation test:** every finished game must have play-by-play (3 known source gaps are documented and excluded, so any new gap fails)
- **Business-rule test:** every finished game has a winner or is a tie
- **Source freshness:** warns if the raw tables haven't loaded in 8 days, errors after 15
- **Continuous integration:** every push loads two seasons into a throwaway Postgres, loads them again to prove no rows are duplicated, then runs all 30 tests. One of the seasons is 2015 because it has the duplicate roster rows and old team codes the models need to handle. → [.github/workflows/ci.yml](.github/workflows/ci.yml)

---

## Findings

**Teams are going for it on 4th down far more often.** For about 20 years they went for it on ~12% of 4th downs (11.9% in 1999, 12.4% in 2015). Since 2018 the rate has nearly doubled, reaching 23.3% in 2025, in line with the league's adoption of analytics. → [analysis/01_fourth_down_go_rate.sql](analysis/01_fourth_down_go_rate.sql)

**Teams at home on average win about 55-61% of their games.** However, some outliers were in 2019 and 2020. The 2020 season had few to no fans in the stadium due to COVID. However, in 2019 the percentage was already low before COVID, so fans are not the only explanation for home-field advantage.
 → [analysis/02_home_field_advantage.sql](analysis/02_home_field_advantage.sql)

**Teams' passing percentage has not changed overall throughout the years.** However, in neutral early downs we do see a slight increase from 2013 onwards jumping from 48%-50% to 53-54% by 2023.
 → [analysis/03_pass_rate.sql](analysis/03_pass_rate.sql)

---

## Run it yourself

Requires Docker Desktop and Python 3.11.

```powershell
copy .env.example .env
docker compose up -d --build                      # warehouse + Airflow (UI: http://localhost:8081)
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\python -m ingest.load_schedules     # all games
.venv\Scripts\python -m ingest.load_pbp           # backfill play-by-play, 1999-present
.venv\Scripts\python -m ingest.load_rosters       # backfill weekly rosters, 2002-present
cd dbt
..\.venv\Scripts\dbt seed
..\.venv\Scripts\dbt build                        # staging + marts + all 30 tests
```

Then switch on the `nfl_weekly` DAG in Airflow to keep it current. To re-run a past period:
```powershell
docker exec nfl-airflow airflow backfill create --dag-id nfl_weekly --from-date 2025-12-01 --to-date 2025-12-08
```

## Known data gaps
- Play-by-play is missing in the source for 3 finished games: `1999_01_BAL_STL`, `2000_03_SD_KC`, `2000_06_BUF_MIA`.
- Weekly rosters start in 2002, so player team history doesn't cover 1999–2001.
- `fct_player_game_stats` is an approximate box score (e.g. two-point attempts count as normal plays); 2024 leaders match official totals within a few yards.

## Project structure
```
ingest/        Python loaders (extract + idempotent load)
dbt/           staging and mart models, tests, macros, team seed
airflow/       Airflow image and the weekly DAG
analysis/      SQL for the findings above
.github/       CI workflow (GitHub Actions)
```
