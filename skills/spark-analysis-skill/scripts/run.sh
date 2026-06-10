#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
DATABASE="${DATABASE:-low_altitude_logistics}"
CHECK_RESULTS="${CHECK_RESULTS:-true}"

export DATABASE
if [[ -n "${DT:-}" ]]; then
  export DT
fi
if [[ -n "${SPARK_MASTER:-}" ]]; then
  export SPARK_MASTER
fi
if [[ -n "${SPARK_DEPLOY_MODE:-}" ]]; then
  export SPARK_DEPLOY_MODE
fi

echo "[spark-analysis-skill] project root: ${PROJECT_ROOT}"
echo "[spark-analysis-skill] database: ${DATABASE}"
if [[ -n "${DT:-}" ]]; then
  echo "[spark-analysis-skill] dt: ${DT}"
else
  echo "[spark-analysis-skill] dt: all"
fi

if [[ -f "${PROJECT_ROOT}/scripts/spark/check_spark_prerequisites.sh" ]]; then
  bash "${PROJECT_ROOT}/scripts/spark/check_spark_prerequisites.sh"
fi

bash "${PROJECT_ROOT}/scripts/spark/run_area_recommendation.sh"

if [[ "${CHECK_RESULTS}" == "true" || "${CHECK_RESULTS}" == "1" ]]; then
  bash "${PROJECT_ROOT}/scripts/spark/check_spark_results.sh"
fi

echo "[spark-analysis-skill] completed."
