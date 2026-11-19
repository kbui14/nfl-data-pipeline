"""Milestone 3: load weekly NFL rosters into raw.rosters_weekly.

Load one season:   python -m ingest.load_rosters --season 2026
Backfill:          python -m ingest.load_rosters --start 2002

Unlike plays, rosters have no reliable unique key: some rows have no player ID,
and 2002-2015 can list one player twice in a week with different statuses.
So instead of an upsert, each season is deleted and reloaded (partition overwrite).
The cleanup of those rows happens later, in dbt.
"""
import argparse
import time

import truststore

truststore.inject_into_ssl()  # use the Windows certificate store for HTTPS

import nflreadpy as nfl  # noqa: E402
import polars as pl  # noqa: E402

from ingest.db import connect, overwrite_partition  # noqa: E402

FIRST_SEASON = 2002  # weekly rosters aren't available before this

ROSTER_COLUMNS = [
    "season", "week", "game_type", "team",
    "gsis_id", "full_name", "position", "depth_chart_position", "jersey_number",
    "status", "birth_date", "height", "weight", "college",
    "years_exp", "entry_year", "rookie_year", "draft_club", "draft_number",
]

# The source changes these columns' types between seasons (height is a decimal
# in 2002 and a whole number in 2026). Pinning them means the table gets the
# same types no matter which season loads first.
ROSTER_TYPES = {
    "jersey_number": pl.String,
    "draft_number": pl.String,
    "height": pl.Float64,
}


def load_season(season: int) -> int:
    start = time.time()

    rosters = nfl.load_rosters_weekly(season).select(ROSTER_COLUMNS).cast(ROSTER_TYPES)

    with connect() as conn:  # one transaction: DELETE + COPY succeed or fail together
        written = overwrite_partition(
            conn, rosters, schema="raw", table="rosters_weekly", column="season", value=season
    )

    print(f"  {season}: {written:>6,} rows in {time.time() - start:.1f}s")
    return written

def main() -> None:
    parser = argparse.ArgumentParser(description="Load weekly NFL rosters into raw.rosters_weekly")
    parser.add_argument("--season", type=int, help="load a single season")
    parser.add_argument("--start", type=int, default=FIRST_SEASON, help="first season of a backfill")
    parser.add_argument("--end", type=int, help="last season of a backfill (default: current)")
    args = parser.parse_args()

    if args.season:
        seasons = [args.season]
    else:
        seasons = range(args.start, (args.end or nfl.get_current_season()) + 1)

    print(f"Loading rosters for {len(seasons)} season(s)...")
    total = sum(load_season(s) for s in seasons)
    print(f"Done: {total:,} roster rows written.")


if __name__ == "__main__":
    main()
