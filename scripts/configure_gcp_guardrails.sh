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
GCS_BRONZE_BUCKET="${GCS_BRONZE_BUCKET:-ecom-etl-499516-ecom-bronze}"
GCS_BRONZE_PREFIX="${GCS_BRONZE_PREFIX:-bronze/cdc_events}"
BIGQUERY_BRONZE_DATASET="${BIGQUERY_BRONZE_DATASET:-bronze}"
GCP_IMPERSONATE_SERVICE_ACCOUNT="${GCP_IMPERSONATE_SERVICE_ACCOUNT:-}"
GCS_BRONZE_RETENTION_DAYS="${GCS_BRONZE_RETENTION_DAYS:-30}"
BIGQUERY_BRONZE_TABLE_RETENTION_DAYS="${BIGQUERY_BRONZE_TABLE_RETENTION_DAYS:-30}"
APPLY_GCP_GUARDRAILS="${APPLY_GCP_GUARDRAILS:-false}"

for command in bq gcloud; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "$command CLI is required." >&2
    exit 1
  fi
done

for days in "$GCS_BRONZE_RETENTION_DAYS" "$BIGQUERY_BRONZE_TABLE_RETENTION_DAYS"; do
  if ! [[ "$days" =~ ^[0-9]+$ ]] || (( days < 7 )); then
    echo "Retention must be an integer of at least 7 days: $days" >&2
    exit 1
  fi
done

if [[ -n "$GCP_IMPERSONATE_SERVICE_ACCOUNT" ]]; then
  export CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT="$GCP_IMPERSONATE_SERVICE_ACCOUNT"
fi

table_expiration_seconds=$((BIGQUERY_BRONZE_TABLE_RETENTION_DAYS * 86400))
echo "GCP guardrail plan:"
echo "  GCS: delete gs://$GCS_BRONZE_BUCKET/$GCS_BRONZE_PREFIX/ objects after $GCS_BRONZE_RETENTION_DAYS days"
echo "  BigQuery: expire new $BIGQUERY_BRONZE_DATASET tables after $BIGQUERY_BRONZE_TABLE_RETENTION_DAYS days"
echo "  Query cap: ${BQ_MAXIMUM_BYTES_BILLED:-1073741824} bytes per validation/dbt query"

if [[ "${APPLY_GCP_GUARDRAILS,,}" != "true" ]]; then
  echo "Preview only. Re-run with APPLY_GCP_GUARDRAILS=true to apply retention policies."
  exit 0
fi

lifecycle_file="$(mktemp)"
trap 'rm -f "$lifecycle_file"' EXIT
cat > "$lifecycle_file" <<JSON
{
  "rule": [
    {
      "action": {"type": "Delete"},
      "condition": {
        "age": $GCS_BRONZE_RETENTION_DAYS,
        "matchesPrefix": ["$GCS_BRONZE_PREFIX/"]
      }
    }
  ]
}
JSON

gcloud storage buckets update "gs://$GCS_BRONZE_BUCKET" \
  --project="$GCP_PROJECT_ID" \
  --lifecycle-file="$lifecycle_file"

bq --project_id="$GCP_PROJECT_ID" update \
  --default_table_expiration "$table_expiration_seconds" \
  "$GCP_PROJECT_ID:$BIGQUERY_BRONZE_DATASET"

echo "Applied GCS and BigQuery Bronze retention guardrails."
