#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "${PROJECT_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_ROOT}/.env"
  set +a
fi

SPARK_IMAGE="${SPARK_IMAGE:-bitnamilegacy/spark:3.5.1-debian-12-r9}"
SPARK_EXECUTION_MODE="${SPARK_EXECUTION_MODE:-docker}"
BRONZE_PATH="${BRONZE_PATH:-${BRONZE_OUTPUT_PATH:-/opt/ecom-etl/data/bronze/cdc_events}}"
EXPECTED_TABLES="${EXPECTED_TABLES:-user_events,products_inventory}"

if [[ "${SPARK_EXECUTION_MODE}" == "direct" ]]; then
  exec spark-submit \
    --master 'local[*]' \
    "${PROJECT_ROOT}/spark_jobs/validate_bronze.py" \
    --path "${BRONZE_PATH}" \
    --expected-tables "${EXPECTED_TABLES}" \
    "$@"
fi

if [[ "${SPARK_EXECUTION_MODE}" != "docker" ]]; then
  echo "Unsupported SPARK_EXECUTION_MODE: ${SPARK_EXECUTION_MODE}" >&2
  exit 1
fi

docker run --rm \
  -v "${PROJECT_ROOT}:/opt/ecom-etl" \
  "${SPARK_IMAGE}" \
  spark-submit /opt/ecom-etl/spark_jobs/validate_bronze.py \
  --path "${BRONZE_PATH}" \
  --expected-tables "${EXPECTED_TABLES}" \
  "$@"
