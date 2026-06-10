#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
STATUS_CHECKS="${STATUS_CHECKS:-hdfs,hive,spark,mysql,backend,storage}"
STATUS_STRICT="${STATUS_STRICT:-false}"
RUN_INDICATOR="${RUN_INDICATOR:-true}"

export RUN_ID
export STATUS_CHECKS
export STATUS_STRICT

echo "[pipeline] project root: ${PROJECT_ROOT}"
echo "[pipeline] run id: ${RUN_ID}"
echo "[pipeline] status checks: ${STATUS_CHECKS}"

echo "============================================================"
echo "[pipeline] running pipeline status skill"
echo "============================================================"
bash "${PROJECT_ROOT}/skills/pipeline-status-skill/scripts/run.sh"

if [[ "${RUN_INDICATOR}" == "true" || "${RUN_INDICATOR}" == "1" ]]; then
  echo "============================================================"
  echo "[pipeline] running indicator analysis skill"
  echo "============================================================"
  bash "${PROJECT_ROOT}/skills/indicator-analysis-skill/scripts/run.sh"
fi

export RUN_STATUS=false
export REPORT_TYPE="status-report"
export REPORT_TITLE="Low Altitude Logistics Pipeline Status Report"

echo "============================================================"
echo "[pipeline] generating consolidated report"
echo "============================================================"
bash "${PROJECT_ROOT}/skills/report-generation-skill/scripts/run.sh"

echo "[pipeline] status/report flow completed."
