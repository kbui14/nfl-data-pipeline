"""Database helpers shared by every loader.

The key idea here is the *idempotent upsert*: loading the same data twice
leaves the table exactly the same as loading it once. That is what lets us
safely re-run any load (after a failure, or when the NFL corrects a stat).
"""
import os

import polars as pl
import psycopg
from dotenv import load_dotenv

load_dotenv()

# How each Polars column type is stored in PostgreSQL.
# Anything not listed here (lists, structs, etc.) is stored as text.
PG_TYPES = {
    pl.Int8: "smallint", pl.Int16: "smallint", pl.Int32: "integer", pl.Int64: "bigint",
    pl.UInt8: "smallint", pl.UInt16: "integer", pl.UInt32: "bigint", pl.UInt64: "numeric",
    pl.Float32: "real", pl.Float64: "double precision",
    pl.Boolean: "boolean", pl.Utf8: "text", pl.Date: "date",
}


def pg_type(dtype) -> str:
    if isinstance(dtype, pl.Datetime):
        return "timestamptz"
    return PG_TYPES.get(dtype.base_type(), "text")


def connect() -> psycopg.Connection:
    """Open a connection to the warehouse using settings from .env."""
    return psycopg.connect(
        host=os.getenv("WAREHOUSE_HOST", "localhost"),
        port=os.getenv("WAREHOUSE_PORT", "5434"),
        dbname=os.getenv("WAREHOUSE_DB", "nfl"),
        user=os.getenv("WAREHOUSE_USER", "nfl"),
        password=os.getenv("WAREHOUSE_PASSWORD"),
    )


def ensure_table(conn, df: pl.DataFrame, schema: str, table: str, key_cols: list[str]) -> None:
    """Create the table if it's missing, and add any new columns the source started sending.

    Adding new columns automatically is a simple form of *schema evolution*:
    if nflverse adds a column next season, the pipeline keeps working.
    """
    cols = ",\n  ".join(f'"{c}" {pg_type(t)}' for c, t in df.schema.items())
    keys = ", ".join(f'"{k}"' for k in key_cols)
    conn.execute(f"""
        CREATE TABLE IF NOT EXISTS {schema}.{table} (
          {cols},
          _loaded_at timestamptz NOT NULL DEFAULT now(),
          PRIMARY KEY ({keys})
        )""")
    for c, t in df.schema.items():
        conn.execute(f'ALTER TABLE {schema}.{table} ADD COLUMN IF NOT EXISTS "{c}" {pg_type(t)}')


def upsert(conn, df: pl.DataFrame, schema: str, table: str, key_cols: list[str]) -> int:
    """Insert new rows and update existing ones, matched on key_cols.

    Steps:
      1. COPY the data into a temporary table (COPY is Postgres's fastest bulk load).
      2. INSERT ... ON CONFLICT DO UPDATE from the temp table into the real one.
    Returns the number of rows written.
    """
    ensure_table(conn, df, schema, table, key_cols)
    col_list = ", ".join(f'"{c}"' for c in df.columns)
    updates = ", ".join(f'"{c}" = EXCLUDED."{c}"' for c in df.columns if c not in key_cols)
    keys = ", ".join(f'"{k}"' for k in key_cols)

    with conn.cursor() as cur:
        cur.execute(f"CREATE TEMP TABLE _staging (LIKE {schema}.{table} INCLUDING DEFAULTS) ON COMMIT DROP")
        with cur.copy(f"COPY _staging ({col_list}) FROM STDIN") as copy:
            for row in df.iter_rows():
                copy.write_row(row)
        cur.execute(f"""
            INSERT INTO {schema}.{table} ({col_list})
            SELECT {col_list} FROM _staging
            ON CONFLICT ({keys}) DO UPDATE SET {updates}, _loaded_at = now()""")
        return cur.rowcount
