"""Milestone 2: load play-by-play data into raw.plays, one season at a time.

Load one season:            python -m ingest.load_pbp --season 2026
Backfill a range:           python -m ingest.load_pbp --start 1999 --end 2026

Each season is its own transaction. If the backfill crashes on 2013,
seasons 1999-2012 are already saved; just re-run from 2013.
"""
import argparse
import time

import truststore

truststore.inject_into_ssl()  # use the Windows certificate store for HTTPS

import nflreadpy as nfl  # noqa: E402
import polars as pl  # noqa: E402

from ingest.db import connect, upsert  # noqa: E402
from ingest.pbp_columns import PBP_COLUMNS  # noqa: E402

FIRST_SEASON = 1999  # nflverse play-by-play starts here
KEY = ["game_id", "play_id"]  # together, these identify exactly one play


def load_season(season: int) -> int:
    start = time.time()
    plays = (
        nfl.load_pbp(season)
        .select(PBP_COLUMNS)
        # play_id arrives as a decimal (e.g. 40.0). It's a whole-number ID,
        # and keys should never be floating point, so convert it.
        .with_columns(pl.col("play_id").cast(pl.Int64))
    )

    with connect() as conn:  # one transaction per season: all or nothing
        written = upsert(conn, plays, schema="raw", table="plays", key_cols=KEY)

    print(f"  {season}: {written:>6,} plays in {time.time() - start:.1f}s")
    return written


def main() -> None:
    parser = argparse.ArgumentParser(description="Load NFL play-by-play into raw.plays")
    parser.add_argument("--season", type=int, help="load a single season")
    parser.add_argument("--start", type=int, default=FIRST_SEASON, help="first season of a backfill")
    parser.add_argument("--end", type=int, help="last season of a backfill (default: current)")
    args = parser.parse_args()

    if args.season:
        seasons = [args.season]
    else:
        seasons = range(args.start, (args.end or nfl.get_current_season()) + 1)

    print(f"Loading play-by-play for {len(seasons)} season(s)...")
    total = sum(load_season(s) for s in seasons)
    print(f"Done: {total:,} plays written.")


if __name__ == "__main__":
    main()
