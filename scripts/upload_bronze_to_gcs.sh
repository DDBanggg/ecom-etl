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
LOCAL_BRONZE_PATH="${LOCAL_BRONZE_PATH:-$PROJECT_ROOT/data/bronze/cdc_events}"
GCP_IMPERSONATE_SERVICE_ACCOUNT="${GCP_IMPERSONATE_SERVICE_ACCOUNT:-}"
DEST_ROOT="gs://$GCS_BRONZE_BUCKET/$GCS_BRONZE_PREFIX"

if ! command -v gcloud >/dev/null 2>&1; then
  echo "gcloud CLI is required." >&2
  exit 1
fi

if [[ ! -d "$LOCAL_BRONZE_PATH" ]]; then
  echo "Local Bronze path does not exist: $LOCAL_BRONZE_PATH" >&2
  exit 1
fi

mapfile -t parquet_files < <(find "$LOCAL_BRONZE_PATH" -type f -name '*.parquet' | sort)
if [[ "${#parquet_files[@]}" -eq 0 ]]; then
  echo "No parquet files found under: $LOCAL_BRONZE_PATH" >&2
  exit 1
fi

GCLOUD_FLAGS=(--project="$GCP_PROJECT_ID")
if [[ -n "$GCP_IMPERSONATE_SERVICE_ACCOUNT" ]]; then
  GCLOUD_FLAGS+=(--impersonate-service-account="$GCP_IMPERSONATE_SERVICE_ACCOUNT")
fi

echo "Uploading ${#parquet_files[@]} Bronze parquet files to $DEST_ROOT"
for file in "${parquet_files[@]}"; do
  rel_path="${file#"$LOCAL_BRONZE_PATH"/}"
  gcloud "${GCLOUD_FLAGS[@]}" storage cp "$file" "$DEST_ROOT/$rel_path"
done

echo "Uploaded Bronze parquet files:"
gcloud "${GCLOUD_FLAGS[@]}" storage ls "$DEST_ROOT/**" | grep '\.parquet$' || true
