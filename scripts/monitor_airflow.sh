#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -f "$PROJECT_ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$PROJECT_ROOT/.env"
  set +a
fi

AIRFLOW_HEALTH_URL="${AIRFLOW_HEALTH_URL:-http://localhost:8080/health}"
AIRFLOW_MONITOR_MAX_RUN_AGE_HOURS="${AIRFLOW_MONITOR_MAX_RUN_AGE_HOURS:-36}"
AIRFLOW_MONITOR_DAGS="${AIRFLOW_MONITOR_DAGS:-local_bronze_to_dbt,gcp_bronze_to_bigquery_dbt}"

for command in curl docker python3; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "$command is required." >&2
    exit 1
  fi
done

health_json="$(curl --fail --silent --show-error "$AIRFLOW_HEALTH_URL")"
HEALTH_JSON="$health_json" python3 - <<'PY'
import json
import os

health = json.loads(os.environ["HEALTH_JSON"])
for component in ("metadatabase", "scheduler"):
    status = health.get(component, {}).get("status")
    if status != "healthy":
        raise SystemExit(f"Airflow {component} is not healthy: {status}")
print("[ok] Airflow metadatabase and scheduler are healthy")
PY

IFS=',' read -r -a dag_ids <<< "$AIRFLOW_MONITOR_DAGS"
for dag_id in "${dag_ids[@]}"; do
  dag_id="${dag_id//[[:space:]]/}"
  runs_json="$(
    cd "$PROJECT_ROOT"
    docker compose --profile airflow exec -T airflow-scheduler \
      airflow dags list-runs --dag-id "$dag_id" --output json --no-backfill
  )"

  RUNS_JSON="$runs_json" python3 - "$dag_id" "$AIRFLOW_MONITOR_MAX_RUN_AGE_HOURS" <<'PY'
import json
import os
import sys
from datetime import datetime, timezone

dag_id = sys.argv[1]
max_age_hours = float(sys.argv[2])
runs = json.loads(os.environ["RUNS_JSON"])
if not runs:
    raise SystemExit(f"No runs found for {dag_id}")

latest = max(runs, key=lambda run: run["execution_date"])
state = latest["state"]
if state != "success":
    raise SystemExit(
        f"Latest run for {dag_id} is {state}: {latest['run_id']}"
    )

completed_at = latest.get("end_date") or latest.get("start_date")
completed = datetime.fromisoformat(completed_at.replace("Z", "+00:00"))
age_hours = (datetime.now(timezone.utc) - completed).total_seconds() / 3600
if age_hours > max_age_hours:
    raise SystemExit(
        f"Latest successful run for {dag_id} is stale: {age_hours:.1f}h"
    )

print(
    f"[ok] {dag_id}: {latest['run_id']} success, age {age_hours:.1f}h"
)
PY
done
