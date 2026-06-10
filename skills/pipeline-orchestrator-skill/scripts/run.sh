#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
PIPELINE_MODE="${PIPELINE_MODE:-full}"
PIPELINE_STAGES="${PIPELINE_STAGES:-}"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/agentic-pipeline}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
LOG_FILE="${LOG_DIR}/pipeline_${RUN_ID}.log"
SUMMARY_FILE="${LOG_DIR}/pipeline_${RUN_ID}_summary.tsv"

mkdir -p "${LOG_DIR}"

resolve_stages() {
  if [[ -n "${PIPELINE_STAGES}" ]]; then
    echo "${PIPELINE_STAGES}"
    return
  fi

  case "${PIPELINE_MODE}" in
    full)
      echo "generation,ingestion,hive,quality,spark,mysql-sync"
      ;;
    refresh-existing-data)
      echo "ingestion,hive,quality,spark,mysql-sync"
      ;;
    hive-to-spark)
      echo "hive,quality,spark,mysql-sync"
      ;;
    quality-only)
      echo "quality"
      ;;
    spark-only)
      echo "spark"
      ;;
    hive-only)
      echo "hive"
      ;;
    *)
      echo "Unsupported PIPELINE_MODE: ${PIPELINE_MODE}" >&2
      echo "Supported modes: full, refresh-existing-data, hive-to-spark, quality-only, spark-only, hive-only" >&2
      exit 1
      ;;
  esac
}

skill_script_for_stage() {
  local stage="$1"
  case "${stage}" in
    generation)
      echo "${PROJECT_ROOT}/skills/data-generation-skill/scripts/run.sh"
      ;;
    ingestion)
      echo "${PROJECT_ROOT}/skills/data-ingestion-skill/scripts/run.sh"
      ;;
    hive)
      echo "${PROJECT_ROOT}/skills/hive-warehouse-skill/scripts/run.sh"
      ;;
    quality)
      echo "${PROJECT_ROOT}/skills/dwd-quality-skill/scripts/run.sh"
      ;;
    spark)
      echo "${PROJECT_ROOT}/skills/spark-analysis-skill/scripts/run.sh"
      ;;
    mysql-sync|mysql)
      echo "${PROJECT_ROOT}/skills/mysql-sync-skill/scripts/run.sh"
      ;;
    *)
      echo "Unsupported pipeline stage: ${stage}" >&2
      echo "Supported stages: generation, ingestion, hive, quality, spark, mysql-sync" >&2
      exit 1
      ;;
  esac
}

trim_stage() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  echo "${value}"
}

run_stage() {
  local stage="$1"
  local script_path
  local start_epoch
  local end_epoch
  local duration
  local status

  script_path="$(skill_script_for_stage "${stage}")"
  if [[ ! -f "${script_path}" ]]; then
    echo "Skill script not found for stage '${stage}': ${script_path}" | tee -a "${LOG_FILE}" >&2
    exit 1
  fi

  start_epoch="$(date +%s)"
  echo "============================================================" | tee -a "${LOG_FILE}"
  echo "[pipeline-orchestrator-skill] stage '${stage}' started at $(date '+%F %T')" | tee -a "${LOG_FILE}"
  echo "[pipeline-orchestrator-skill] script: ${script_path}" | tee -a "${LOG_FILE}"
  echo "============================================================" | tee -a "${LOG_FILE}"

  if bash "${script_path}" 2>&1 | tee -a "${LOG_FILE}"; then
    status="SUCCESS"
  else
    status="FAILED"
  fi

  end_epoch="$(date +%s)"
  duration=$((end_epoch - start_epoch))
  printf "%s\t%s\t%s\t%s\n" "${stage}" "${status}" "${duration}" "${script_path}" >> "${SUMMARY_FILE}"
  echo "[pipeline-orchestrator-skill] stage '${stage}' finished with ${status} in ${duration}s" | tee -a "${LOG_FILE}"

  if [[ "${status}" != "SUCCESS" ]]; then
    echo "[pipeline-orchestrator-skill] stopped because stage '${stage}' failed." | tee -a "${LOG_FILE}" >&2
    echo "[pipeline-orchestrator-skill] log file: ${LOG_FILE}" >&2
    exit 1
  fi
}

STAGE_CSV="$(resolve_stages)"

echo "stage	status	duration_seconds	script" > "${SUMMARY_FILE}"
echo "[pipeline-orchestrator-skill] project root: ${PROJECT_ROOT}" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] run id: ${RUN_ID}" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] mode: ${PIPELINE_MODE}" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] stages: ${STAGE_CSV}" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] log file: ${LOG_FILE}" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] summary file: ${SUMMARY_FILE}" | tee -a "${LOG_FILE}"

IFS=',' read -r -a STAGES <<< "${STAGE_CSV}"
for raw_stage in "${STAGES[@]}"; do
  stage="$(trim_stage "${raw_stage}")"
  if [[ -z "${stage}" ]]; then
    continue
  fi
  run_stage "${stage}"
done

echo "============================================================" | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] pipeline completed successfully." | tee -a "${LOG_FILE}"
echo "[pipeline-orchestrator-skill] summary:" | tee -a "${LOG_FILE}"
cat "${SUMMARY_FILE}" | tee -a "${LOG_FILE}"
