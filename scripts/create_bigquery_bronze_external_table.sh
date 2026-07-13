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
GCP_LOCATION="${GCP_LOCATION:-asia-southeast1}"
GCS_BRONZE_BUCKET="${GCS_BRONZE_BUCKET:-ecom-etl-499516-ecom-bronze}"
GCS_BRONZE_PREFIX="${GCS_BRONZE_PREFIX:-bronze/cdc_events}"
BIGQUERY_BRONZE_DATASET="${BIGQUERY_BRONZE_DATASET:-bronze}"
TABLE_NAME="${BIGQUERY_BRONZE_TABLE:-cdc_events}"
GCP_IMPERSONATE_SERVICE_ACCOUNT="${GCP_IMPERSONATE_SERVICE_ACCOUNT:-}"
BQ_MAXIMUM_BYTES_BILLED="${BQ_MAXIMUM_BYTES_BILLED:-1073741824}"
SOURCE_URI="gs://$GCS_BRONZE_BUCKET/$GCS_BRONZE_PREFIX/*.parquet"
SOURCE_PREFIX="gs://$GCS_BRONZE_BUCKET/$GCS_BRONZE_PREFIX/"
TABLE_ID="$GCP_PROJECT_ID:$BIGQUERY_BRONZE_DATASET.$TABLE_NAME"
TMP_DEF="$(mktemp)"

cleanup() {
  rm -f "$TMP_DEF"
}
trap cleanup EXIT

if ! command -v bq >/dev/null 2>&1; then
  echo "bq CLI is required." >&2
  exit 1
fi

BQ_FLAGS=(--project_id="$GCP_PROJECT_ID" --location="$GCP_LOCATION")
if [[ -n "$GCP_IMPERSONATE_SERVICE_ACCOUNT" ]]; then
  export CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT="$GCP_IMPERSONATE_SERVICE_ACCOUNT"
fi

bq "${BQ_FLAGS[@]}" mkdef \
  --source_format=PARQUET \
  --hive_partitioning_mode=AUTO \
  --hive_partitioning_source_uri_prefix="$SOURCE_PREFIX" \
  "$SOURCE_URI" > "$TMP_DEF"

if bq "${BQ_FLAGS[@]}" show "$TABLE_ID" >/dev/null 2>&1; then
  bq "${BQ_FLAGS[@]}" rm -f -t "$TABLE_ID"
fi

bq "${BQ_FLAGS[@]}" mk \
  --external_table_definition="$TMP_DEF" \
  "$TABLE_ID"

echo "Created external table: $TABLE_ID"
bq "${BQ_FLAGS[@]}" query \
  --use_legacy_sql=false \
  --maximum_bytes_billed="$BQ_MAXIMUM_BYTES_BILLED" \
  "select source_table, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_BRONZE_DATASET.$TABLE_NAME\` group by source_table order by source_table"
