"""Milestone 1: load every NFL game (1999 to now) into raw.games.

Run it:   python -m ingest.load_schedules

Run it twice and the row count stays the same. That's idempotency.
Run it next week and games that were scheduled (no score yet) get their
final scores filled in, because the upsert updates existing rows.
"""
import truststore

truststore.inject_into_ssl()  # use the Windows certificate store for HTTPS

import nflreadpy as nfl  # noqa: E402

from ingest.db import connect, upsert  # noqa: E402


def main() -> None:
    print("Downloading schedules from nflverse...")
    games = nfl.load_schedules()
    print(f"  got {games.height:,} games, {games['season'].min()}-{games['season'].max()}")

    with connect() as conn:  # commits on success, rolls back on error
        written = upsert(conn, games, schema="raw", table="games", key_cols=["game_id"])
        total = conn.execute("SELECT count(*) FROM raw.games").fetchone()[0]

    print(f"  upserted {written:,} rows -> raw.games now has {total:,} rows")


if __name__ == "__main__":
    main()
