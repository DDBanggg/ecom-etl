#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRONZE_DIR="${BRONZE_DIR:-${PROJECT_ROOT}/data/bronze}"
BRONZE_CHECKPOINT_DIR="${BRONZE_CHECKPOINT_DIR:-${PROJECT_ROOT}/checkpoints/spark/bronze_cdc_events}"

if [[ "${CONFIRM_RESET_LOCAL_BRONZE:-}" != "yes" ]]; then
  echo "This removes local Bronze output and its Spark checkpoint."
  echo "Set CONFIRM_RESET_LOCAL_BRONZE=yes to continue."
  echo "Targets:"
  echo "  ${BRONZE_DIR}"
  echo "  ${BRONZE_CHECKPOINT_DIR}"
  exit 1
fi

rm -rf "${BRONZE_DIR}" "${BRONZE_CHECKPOINT_DIR}"

echo "Removed local Bronze output and checkpoint."
