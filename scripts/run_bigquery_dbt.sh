#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -f "$PROJECT_ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$PROJECT_ROOT/.env"
  set +a
fi

GCP_PROJECT_ID="${GCP_PROJECT_ID:-ecom-etl-499516}"
BIGQUERY_BRONZE_DATASET="${BIGQUERY_BRONZE_DATASET:-bronze}"
DBT_PROJECT_DIR="${DBT_PROJECT_DIR:-$PROJECT_ROOT/dbt_project}"
DBT_BIN="${DBT_BIN:-$PROJECT_ROOT/venv/bin/dbt}"

if [[ ! -x "$DBT_BIN" ]]; then
  echo "dbt not found at $DBT_BIN" >&2
  echo "Install dependencies with: $PROJECT_ROOT/venv/bin/pip install -r $PROJECT_ROOT/requirements-dev.txt" >&2
  exit 1
fi

cd "$DBT_PROJECT_DIR"
"$DBT_BIN" debug --profiles-dir . --target bigquery
"$DBT_BIN" run --profiles-dir . --target bigquery --vars "{bronze_database: $GCP_PROJECT_ID, bronze_schema: $BIGQUERY_BRONZE_DATASET}"
"$DBT_BIN" test --profiles-dir . --target bigquery --vars "{bronze_database: $GCP_PROJECT_ID, bronze_schema: $BIGQUERY_BRONZE_DATASET}"