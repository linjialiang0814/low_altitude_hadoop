#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

DRY_RUN="${DRY_RUN:-true}"
CONFIRM_RESET="${CONFIRM_RESET:-false}"

RESET_HDFS="${RESET_HDFS:-true}"
RESET_HIVE="${RESET_HIVE:-true}"
RESET_MYSQL="${RESET_MYSQL:-true}"
RESET_LOCAL_RAW="${RESET_LOCAL_RAW:-false}"
RESET_LOGS="${RESET_LOGS:-false}"

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"
DATABASE="${DATABASE:-low_altitude_logistics}"
MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"

LOCAL_RAW_DIR="${LOCAL_RAW_DIR:-${PROJECT_ROOT}/data-samples/raw}"
LOG_DIRS=(
  "${PROJECT_ROOT}/logs/engineering"
  "${PROJECT_ROOT}/logs/agentic-pipeline"
  "${PROJECT_ROOT}/logs/agentic-pipeline-status"
  "${PROJECT_ROOT}/logs/indicator-analysis"
  "${PROJECT_ROOT}/logs/report-generation"
)

MYSQL_RESULT_TABLES=(
  area_recommendation
  area_overall_recommendation
  area_time_slot_recommendation
  delivery_mode_compare
  route_efficiency_rank
  map_area_node
  map_route_edge
)

say() {
  echo "[reset-demo-data] $*"
}

run_or_preview() {
  local description="$1"
  shift

  if [[ "${DRY_RUN}" == "true" || "${DRY_RUN}" == "1" ]]; then
    say "DRY RUN: ${description}"
    printf '  command:'
    printf ' %q' "$@"
    printf '\n'
    return 0
  fi

  say "RUN: ${description}"
  "$@"
}

require_command() {
  local command_name="$1"
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    say "required command not found: ${command_name}" >&2
    exit 1
  fi
}

guard_real_reset() {
  if [[ "${DRY_RUN}" == "true" || "${DRY_RUN}" == "1" ]]; then
    return 0
  fi

  if [[ "${CONFIRM_RESET}" != "true" && "${CONFIRM_RESET}" != "1" ]]; then
    say "refusing to reset because CONFIRM_RESET is not true."
    say "Use DRY_RUN=false CONFIRM_RESET=true only after checking the preview output."
    exit 1
  fi
}

reset_hdfs() {
  require_command hdfs
  run_or_preview "remove HDFS demo root ${HDFS_ROOT}" hdfs dfs -rm -r -skipTrash "${HDFS_ROOT}"
}

reset_hive() {
  require_command hive
  run_or_preview "drop Hive database ${DATABASE}" hive --hiveconf hive.execution.engine=mr -e "DROP DATABASE IF EXISTS ${DATABASE} CASCADE;"
}

reset_mysql() {
  require_command mysql

  local sql="SET FOREIGN_KEY_CHECKS=0;"
  local table
  for table in "${MYSQL_RESULT_TABLES[@]}"; do
    sql="${sql} TRUNCATE TABLE ${table};"
  done
  sql="${sql} SET FOREIGN_KEY_CHECKS=1;"

  run_or_preview "truncate MySQL result tables in ${MYSQL_DATABASE}" mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}" -e "${sql}"
}

reset_local_raw() {
  if [[ ! -d "${LOCAL_RAW_DIR}" ]]; then
    say "local raw directory not found, skip: ${LOCAL_RAW_DIR}"
    return 0
  fi

  run_or_preview "remove generated local raw CSV files under ${LOCAL_RAW_DIR}" find "${LOCAL_RAW_DIR}" -type f -name "*.csv" -delete
}

reset_logs() {
  local dir
  for dir in "${LOG_DIRS[@]}"; do
    if [[ -d "${dir}" ]]; then
      run_or_preview "remove generated logs under ${dir}" find "${dir}" -type f -delete
    else
      say "log directory not found, skip: ${dir}"
    fi
  done
}

say "project root: ${PROJECT_ROOT}"
say "dry run: ${DRY_RUN}"
say "hdfs root: ${HDFS_ROOT}"
say "hive database: ${DATABASE}"
say "mysql database: ${MYSQL_DATABASE}"
say "local raw dir: ${LOCAL_RAW_DIR}"

guard_real_reset

if [[ "${RESET_HDFS}" == "true" || "${RESET_HDFS}" == "1" ]]; then
  reset_hdfs
fi

if [[ "${RESET_HIVE}" == "true" || "${RESET_HIVE}" == "1" ]]; then
  reset_hive
fi

if [[ "${RESET_MYSQL}" == "true" || "${RESET_MYSQL}" == "1" ]]; then
  reset_mysql
fi

if [[ "${RESET_LOCAL_RAW}" == "true" || "${RESET_LOCAL_RAW}" == "1" ]]; then
  reset_local_raw
fi

if [[ "${RESET_LOGS}" == "true" || "${RESET_LOGS}" == "1" ]]; then
  reset_logs
fi

say "reset flow completed."
if [[ "${DRY_RUN}" == "true" || "${DRY_RUN}" == "1" ]]; then
  say "This was a preview. Re-run with DRY_RUN=false CONFIRM_RESET=true to execute."
fi
