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
KAFKA_NETWORK="${KAFKA_NETWORK:-ecom-etl_ecom_network}"
JARS_DIR="${SPARK_JARS_DIR:-/mnt/c/Users/ddb11/.ivy2/jars}"

BOOTSTRAP_SERVERS="${BOOTSTRAP_SERVERS:-${KAFKA_BOOTSTRAP_SERVERS:-kafka:9092}}"
TOPICS="${TOPICS:-${KAFKA_CDC_TOPICS:-ecom.public.user_events,ecom.public.products_inventory}}"
QUERY_NAME="${QUERY_NAME:-bronze_cdc_events}"
TRIGGER="${TRIGGER:-processingTime}"
STARTING_OFFSETS="${STARTING_OFFSETS:-latest}"
OUTPUT_PATH="${OUTPUT_PATH:-${BRONZE_OUTPUT_PATH:-/opt/ecom-etl/data/bronze/cdc_events}}"
CHECKPOINT_PATH="${CHECKPOINT_PATH:-${SPARK_CHECKPOINT_PATH:-/opt/ecom-etl/checkpoints/spark/bronze_cdc_events}}"
PROCESSING_TIME="${PROCESSING_TIME:-30 seconds}"
MAX_OFFSETS_PER_TRIGGER="${MAX_OFFSETS_PER_TRIGGER:-}"

JARS="/opt/spark-jars/org.apache.spark_spark-sql-kafka-0-10_2.12-3.5.0.jar,/opt/spark-jars/org.apache.spark_spark-token-provider-kafka-0-10_2.12-3.5.0.jar,/opt/spark-jars/org.apache.kafka_kafka-clients-3.4.1.jar,/opt/spark-jars/org.apache.commons_commons-pool2-2.11.1.jar"
LOCAL_UID="$(id -u)"
LOCAL_GID="$(id -g)"

cleanup_docker_permissions() {
  docker run --rm \
    --user 0 \
    -v "${PROJECT_ROOT}:/opt/ecom-etl" \
    "${SPARK_IMAGE}" \
    bash -lc "for path in /opt/ecom-etl/checkpoints/spark /opt/ecom-etl/data/bronze; do if [[ -e \"\$path\" ]]; then chown -R ${LOCAL_UID}:${LOCAL_GID} \"\$path\"; fi; done" >/dev/null || true
}

SPARK_ARGS=(
  --bootstrap-servers "${BOOTSTRAP_SERVERS}"
  --topics "${TOPICS}"
  --query-name "${QUERY_NAME}"
  --trigger "${TRIGGER}"
  --starting-offsets "${STARTING_OFFSETS}"
  --processing-time "${PROCESSING_TIME}"
  --output-path "${OUTPUT_PATH}"
  --checkpoint-path "${CHECKPOINT_PATH}"
)

if [[ -n "${MAX_OFFSETS_PER_TRIGGER}" ]]; then
  SPARK_ARGS+=(--max-offsets-per-trigger "${MAX_OFFSETS_PER_TRIGGER}")
fi

if [[ "${SPARK_EXECUTION_MODE}" == "direct" ]]; then
  JARS_DIR="${DIRECT_SPARK_JARS_DIR:-/opt/spark-jars}"
  JARS="${JARS_DIR}/org.apache.spark_spark-sql-kafka-0-10_2.12-3.5.0.jar,${JARS_DIR}/org.apache.spark_spark-token-provider-kafka-0-10_2.12-3.5.0.jar,${JARS_DIR}/org.apache.kafka_kafka-clients-3.4.1.jar,${JARS_DIR}/org.apache.commons_commons-pool2-2.11.1.jar"

  if [[ ! -d "${JARS_DIR}" ]]; then
    echo "Spark jars directory not found: ${JARS_DIR}" >&2
    exit 1
  fi

  exec spark-submit \
    --master 'local[*]' \
    --jars "${JARS}" \
    "${PROJECT_ROOT}/spark_jobs/bronze_streaming.py" \
    "${SPARK_ARGS[@]}" \
    "$@"
fi

if [[ "${SPARK_EXECUTION_MODE}" != "docker" ]]; then
  echo "Unsupported SPARK_EXECUTION_MODE: ${SPARK_EXECUTION_MODE}" >&2
  exit 1
fi

if [[ ! -d "${JARS_DIR}" ]]; then
  echo "Spark jars directory not found: ${JARS_DIR}" >&2
  exit 1
fi

trap cleanup_docker_permissions EXIT

docker run --rm \
  --network "${KAFKA_NETWORK}" \
  --user 0 \
  -v "${PROJECT_ROOT}:/opt/ecom-etl" \
  -v "${JARS_DIR}:/opt/spark-jars" \
  "${SPARK_IMAGE}" \
  spark-submit \
  --jars "${JARS}" \
  /opt/ecom-etl/spark_jobs/bronze_streaming.py \
  "${SPARK_ARGS[@]}" \
  "$@"
