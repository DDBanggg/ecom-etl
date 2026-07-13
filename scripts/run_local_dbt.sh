#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DBT_PROJECT_DIR="${DBT_PROJECT_DIR:-$PROJECT_ROOT/dbt_project}"
DBT_BIN="${DBT_BIN:-$PROJECT_ROOT/venv/bin/dbt}"

if [[ ! -x "$DBT_BIN" ]]; then
  echo "dbt not found at $DBT_BIN" >&2
  echo "Install local dbt dependencies with: $PROJECT_ROOT/venv/bin/pip install -r $PROJECT_ROOT/requirements-dev.txt" >&2
  exit 1
fi

"$PROJECT_ROOT/scripts/prepare_local_dbt_source.sh"

cd "$DBT_PROJECT_DIR"
"$DBT_BIN" run --profiles-dir .
"$DBT_BIN" test --profiles-dir .
