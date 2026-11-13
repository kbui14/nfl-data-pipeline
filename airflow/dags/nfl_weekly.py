"""The weekly NFL pipeline: load this season's data, then rebuild and test the warehouse.

Runs every Tuesday morning, after Monday Night Football. Each task runs the
same command you've been running by hand, just inside the Airflow container.
"""
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

PROJECT = "/opt/project"
VENV = "/opt/airflow/pipeline-venv/bin"


def nfl_season(date) -> int:
    """The NFL season a date belongs to. January/February games count for the
    previous year's season (the 2025 season's Super Bowl is played in February 2026)."""
    return date.year if date.month >= 3 else date.year - 1


# Which season to load, based on the run's date. Every run has run_after
# (scheduled, manual and backfill alike). Manual runs in Airflow 3 have no
# data_interval_end at all, so we don't use it.
SEASON = "{{ nfl_season(dag_run.run_after) }}"

with DAG(
    dag_id="nfl_weekly",
    description="Load NFL games, plays and rosters, then dbt build",
    schedule="0 10 * * 2",            # cron: 10:00 UTC every Tuesday
    start_date=datetime(2026, 9, 1),
    catchup=False,                    # don't automatically run every missed week since start_date
    max_active_runs=1,                # never run two copies at once; they'd write the same tables
    user_defined_macros={"nfl_season": nfl_season},
    default_args={
        "retries": 2,                         # network blips happen; try again before failing
        "retry_delay": timedelta(minutes=5),
    },
    tags=["nfl"],
) as dag:

    load_schedules = BashOperator(
        task_id="load_schedules",
        bash_command=f"cd {PROJECT} && {VENV}/python -m ingest.load_schedules",
    )

    load_pbp = BashOperator(
        task_id="load_pbp",
        bash_command=f"cd {PROJECT} && {VENV}/python -m ingest.load_pbp --season {SEASON}",
    )

    load_rosters = BashOperator(
        task_id="load_rosters",
        bash_command=f"cd {PROJECT} && {VENV}/python -m ingest.load_rosters --season {SEASON}",
    )

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"cd {PROJECT}/dbt && {VENV}/dbt build",
        retries=0,  # a failing dbt test means bad data, not a blip; retrying won't fix it
    )

    load_schedules >> [load_pbp, load_rosters] >> dbt_build
    # TODO(Kevin): set the order the tasks run in, using >>.
    #   load_schedules runs first.
    #   Then load_pbp and load_rosters run AT THE SAME TIME (they don't depend on each other).
    #   dbt_build runs only after BOTH loads finish.
    # Hint: a list in [ ] means "these together", e.g.  a >> [b, c] >> d
    # Until you do this, Airflow runs all four at once, so dbt could build before the data arrives.
