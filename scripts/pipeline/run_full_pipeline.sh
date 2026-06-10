#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
PIPELINE_MODE="${PIPELINE_MODE:-full}"
RUN_ENV_CHECK="${RUN_ENV_CHECK:-true}"
RUN_STATUS_AFTER="${RUN_STATUS_AFTER:-true}"
RUN_REPORT_AFTER="${RUN_REPORT_AFTER:-true}"
STATUS_CHECKS="${STATUS_CHECKS:-hdfs,hive,spark,mysql}"
STATUS_STRICT="${STATUS_STRICT:-true}"

export RUN_ID
export PIPELINE_MODE
export STATUS_CHECKS
export STATUS_STRICT

run_step() {
  local title="$1"
  shift
  echo "============================================================"
  echo "[pipeline] ${title}"
  echo "============================================================"
  "$@"
}

echo "[pipeline] project root: ${PROJECT_ROOT}"
echo "[pipeline] run id: ${RUN_ID}"
echo "[pipeline] mode: ${PIPELINE_MODE}"

if [[ "${RUN_ENV_CHECK}" == "true" || "${RUN_ENV_CHECK}" == "1" ]]; then
  run_step "checking local environment" bash "${PROJECT_ROOT}/scripts/pipeline/check_environment.sh"
else
  echo "[pipeline] environment check skipped."
fi

run_step "running agentic pipeline orchestrator" bash "${PROJECT_ROOT}/skills/pipeline-orchestrator-skill/scripts/run.sh"

if [[ "${RUN_STATUS_AFTER}" == "true" || "${RUN_STATUS_AFTER}" == "1" ]]; then
  run_step "checking pipeline status" bash "${PROJECT_ROOT}/skills/pipeline-status-skill/scripts/run.sh"
else
  echo "[pipeline] status check skipped."
fi

if [[ "${RUN_REPORT_AFTER}" == "true" || "${RUN_REPORT_AFTER}" == "1" ]]; then
  export RUN_STATUS=false
  export RUN_INDICATOR=true
  export REPORT_TYPE="engineering-pipeline"
  export REPORT_TITLE="Low Altitude Logistics Pipeline Run Report"
  run_step "generating run report" bash "${PROJECT_ROOT}/skills/report-generation-skill/scripts/run.sh"
else
  echo "[pipeline] report generation skipped."
fi

echo "============================================================"
echo "[pipeline] completed successfully."
echo "[pipeline] key log directories:"
echo "- ${PROJECT_ROOT}/logs/engineering"
echo "- ${PROJECT_ROOT}/logs/agentic-pipeline"
echo "- ${PROJECT_ROOT}/logs/agentic-pipeline-status"
echo "- ${PROJECT_ROOT}/logs/indicator-analysis"
echo "- ${PROJECT_ROOT}/logs/report-generation"
