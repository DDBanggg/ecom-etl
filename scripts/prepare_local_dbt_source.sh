#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DBT_PROJECT_DIR="${DBT_PROJECT_DIR:-$PROJECT_ROOT/dbt_project}"
DUCKDB_PATH="${DUCKDB_PATH:-$DBT_PROJECT_DIR/ecom_etl.duckdb}"
BRONZE_PARQUET_GLOB="${BRONZE_PARQUET_GLOB:-$PROJECT_ROOT/data/bronze/cdc_events/**/*.parquet}"
PYTHON_BIN="${PYTHON_BIN:-$PROJECT_ROOT/venv/bin/python}"

if [[ ! -x "$PYTHON_BIN" ]]; then
  echo "Python not found at $PYTHON_BIN" >&2
  echo "Activate or create the project venv first." >&2
  exit 1
fi

"$PYTHON_BIN" - "$DUCKDB_PATH" "$BRONZE_PARQUET_GLOB" <<'PY'
import glob
import sys
from pathlib import Path

import duckdb

duckdb_path = Path(sys.argv[1])
bronze_glob = sys.argv[2]

files = sorted(glob.glob(bronze_glob, recursive=True))
if not files:
    raise SystemExit(f"No Bronze parquet files matched: {bronze_glob}")

duckdb_path.parent.mkdir(parents=True, exist_ok=True)
con = duckdb.connect(str(duckdb_path))
con.execute("create schema if not exists bronze")
bronze_glob_sql = bronze_glob.replace("'", "''")
con.execute(
    f"""
    create or replace view bronze.cdc_events as
    select *
    from read_parquet('{bronze_glob_sql}', hive_partitioning = true)
    """
)

row_count = con.execute("select count(*) from bronze.cdc_events").fetchone()[0]
by_table = con.execute(
    """
    select source_table, count(*) as rows
    from bronze.cdc_events
    group by source_table
    order by source_table
    """
).fetchall()

print(f"Prepared DuckDB source: {duckdb_path}")
print(f"Bronze parquet files: {len(files)}")
print(f"bronze.cdc_events rows: {row_count}")
for source_table, rows in by_table:
    print(f"  {source_table}: {rows}")
PY
