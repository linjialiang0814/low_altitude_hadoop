#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
GENERATOR_DIR="${PROJECT_ROOT}/data-generator"

START_DATE="${START_DATE:-2026-05-20}"
DAYS="${DAYS:-1}"
AREAS="${AREAS:-12}"
ROUTES="${ROUTES:-30}"
ORDERS_PER_DAY="${ORDERS_PER_DAY:-1000}"
CONTROLS_PER_DAY="${CONTROLS_PER_DAY:-18}"
SEED="${SEED:-20260520}"
ANOMALY_RATE="${ANOMALY_RATE:-0.0}"
ANOMALY_SEED="${ANOMALY_SEED:-20260521}"
OUTPUT_DIR="${OUTPUT_DIR:-${PROJECT_ROOT}/data-samples/raw}"
ALLOW_ANOMALIES="${ALLOW_ANOMALIES:-}"

echo "[data-generation-skill] project root: ${PROJECT_ROOT}"
echo "[data-generation-skill] output dir: ${OUTPUT_DIR}"
echo "[data-generation-skill] start date: ${START_DATE}, days: ${DAYS}, anomaly rate: ${ANOMALY_RATE}"

cd "${GENERATOR_DIR}"

python3 generate_all.py \
  --start-date "${START_DATE}" \
  --days "${DAYS}" \
  --areas "${AREAS}" \
  --routes "${ROUTES}" \
  --orders-per-day "${ORDERS_PER_DAY}" \
  --controls-per-day "${CONTROLS_PER_DAY}" \
  --seed "${SEED}" \
  --anomaly-rate "${ANOMALY_RATE}" \
  --anomaly-seed "${ANOMALY_SEED}" \
  --output-dir "${OUTPUT_DIR}"

VALIDATE_ARGS=(--input-dir "${OUTPUT_DIR}")
if [[ "${ALLOW_ANOMALIES}" == "true" || "${ALLOW_ANOMALIES}" == "1" || ( "${ANOMALY_RATE}" != "0" && "${ANOMALY_RATE}" != "0.0" ) ]]; then
  VALIDATE_ARGS+=(--allow-anomalies)
fi

python3 validate_generated_data.py "${VALIDATE_ARGS[@]}"

echo "[data-generation-skill] completed."
