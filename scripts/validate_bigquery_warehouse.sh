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
BIGQUERY_BRONZE_DATASET="${BIGQUERY_BRONZE_DATASET:-bronze}"
BIGQUERY_SILVER_DATASET="${BIGQUERY_SILVER_DATASET:-silver}"
BIGQUERY_GOLD_DATASET="${BIGQUERY_GOLD_DATASET:-gold}"
BIGQUERY_BRONZE_TABLE="${BIGQUERY_BRONZE_TABLE:-cdc_events}"
GCP_IMPERSONATE_SERVICE_ACCOUNT="${GCP_IMPERSONATE_SERVICE_ACCOUNT:-}"
VALIDATION_SCOPE="${VALIDATION_SCOPE:-warehouse}"
BQ_MAXIMUM_BYTES_BILLED="${BQ_MAXIMUM_BYTES_BILLED:-1073741824}"

if ! command -v bq >/dev/null 2>&1; then
  echo "bq CLI is required." >&2
  exit 1
fi

BQ_FLAGS=(--project_id="$GCP_PROJECT_ID" --location="$GCP_LOCATION")
if [[ -n "$GCP_IMPERSONATE_SERVICE_ACCOUNT" ]]; then
  export CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT="$GCP_IMPERSONATE_SERVICE_ACCOUNT"
fi

BRONZE_TABLES=(
  "$BIGQUERY_BRONZE_DATASET.$BIGQUERY_BRONZE_TABLE"
)

WAREHOUSE_TABLES=(
  "$BIGQUERY_SILVER_DATASET.stg_bronze_cdc_events"
  "$BIGQUERY_SILVER_DATASET.stg_products_inventory_events"
  "$BIGQUERY_SILVER_DATASET.stg_user_events"
  "$BIGQUERY_SILVER_DATASET.silver_inventory_changes"
  "$BIGQUERY_SILVER_DATASET.silver_products_inventory_current"
  "$BIGQUERY_SILVER_DATASET.silver_user_events"
  "$BIGQUERY_GOLD_DATASET.gold_daily_events"
  "$BIGQUERY_GOLD_DATASET.gold_daily_revenue"
  "$BIGQUERY_GOLD_DATASET.gold_funnel_daily"
  "$BIGQUERY_GOLD_DATASET.gold_inventory_daily"
  "$BIGQUERY_GOLD_DATASET.gold_product_performance"
)

case "$VALIDATION_SCOPE" in
  bronze)
    EXPECTED_TABLES=("${BRONZE_TABLES[@]}")
    ;;
  warehouse)
    EXPECTED_TABLES=("${BRONZE_TABLES[@]}" "${WAREHOUSE_TABLES[@]}")
    ;;
  *)
    echo "Unsupported VALIDATION_SCOPE: $VALIDATION_SCOPE" >&2
    echo "Use VALIDATION_SCOPE=bronze or VALIDATION_SCOPE=warehouse." >&2
    exit 1
    ;;
esac

run_query() {
  local title="$1"
  local sql="$2"

  echo
  echo "== $title =="
  bq "${BQ_FLAGS[@]}" query \
    --use_legacy_sql=false \
    --maximum_bytes_billed="$BQ_MAXIMUM_BYTES_BILLED" \
    "$sql"
}

echo "Validating BigQuery warehouse in project: $GCP_PROJECT_ID"
echo "Validation scope: $VALIDATION_SCOPE"

for table in "${EXPECTED_TABLES[@]}"; do
  table_id="$GCP_PROJECT_ID:$table"
  if ! bq "${BQ_FLAGS[@]}" show "$table_id" >/dev/null 2>&1; then
    echo "Missing expected table: $table_id" >&2
    exit 1
  fi
  echo "Found: $table_id"
done

run_query "Bronze source table counts" "
select source_table, count(*) as row_count
from \`$GCP_PROJECT_ID.$BIGQUERY_BRONZE_DATASET.$BIGQUERY_BRONZE_TABLE\`
group by source_table
order by source_table
"

if [[ "$VALIDATION_SCOPE" == "bronze" ]]; then
  echo
  echo "BigQuery Bronze validation PASSED"
  exit 0
fi

run_query "Silver row counts" "
select 'silver_user_events' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_SILVER_DATASET.silver_user_events\`
union all
select 'silver_inventory_changes' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_SILVER_DATASET.silver_inventory_changes\`
union all
select 'silver_products_inventory_current' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_SILVER_DATASET.silver_products_inventory_current\`
order by model_name
"

run_query "Gold row counts" "
select 'gold_daily_events' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_daily_events\`
union all
select 'gold_daily_revenue' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_daily_revenue\`
union all
select 'gold_funnel_daily' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_funnel_daily\`
union all
select 'gold_inventory_daily' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_inventory_daily\`
union all
select 'gold_product_performance' as model_name, count(*) as row_count from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_product_performance\`
order by model_name
"

run_query "Revenue smoke metrics" "
select
  count(*) as revenue_days,
  coalesce(sum(gross_revenue), 0) as gross_revenue,
  coalesce(sum(purchase_events), 0) as purchase_events
from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_daily_revenue\`
"

run_query "Funnel smoke metrics" "
select
  count(*) as funnel_days,
  coalesce(sum(view_sessions), 0) as view_sessions,
  coalesce(sum(cart_sessions), 0) as cart_sessions,
  coalesce(sum(purchase_sessions), 0) as purchase_sessions
from \`$GCP_PROJECT_ID.$BIGQUERY_GOLD_DATASET.gold_funnel_daily\`
"

echo
echo "BigQuery warehouse validation PASSED"
