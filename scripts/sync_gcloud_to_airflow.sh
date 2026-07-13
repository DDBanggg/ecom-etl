#!/usr/bin/env bash
set -euo pipefail

GCLOUD_CONFIG_DIR="${GCLOUD_CONFIG_DIR:-$HOME/.config/gcloud}"
AIRFLOW_CONTAINER="${AIRFLOW_CONTAINER:-ecom_airflow_webserver}"
TARGET_DIR="/home/airflow/.config/gcloud"

if [[ ! -d "${GCLOUD_CONFIG_DIR}" ]]; then
  echo "gcloud config directory not found: ${GCLOUD_CONFIG_DIR}" >&2
  exit 1
fi

if ! docker inspect "${AIRFLOW_CONTAINER}" >/dev/null 2>&1; then
  echo "Airflow container not found: ${AIRFLOW_CONTAINER}" >&2
  exit 1
fi

AIRFLOW_UID="$(docker exec "${AIRFLOW_CONTAINER}" id -u)"

docker exec --user 0 "${AIRFLOW_CONTAINER}" \
  bash -lc "mkdir -p '${TARGET_DIR}' && find '${TARGET_DIR}' -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +"

tar -C "${GCLOUD_CONFIG_DIR}" -cf - . \
  | docker exec --interactive --user 0 "${AIRFLOW_CONTAINER}" \
      tar -C "${TARGET_DIR}" -xf -

docker exec --user 0 "${AIRFLOW_CONTAINER}" \
  chown -R "${AIRFLOW_UID}:0" "${TARGET_DIR}"

echo "Synced gcloud config into ${AIRFLOW_CONTAINER}:${TARGET_DIR}"
