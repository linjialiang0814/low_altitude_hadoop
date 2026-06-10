#!/usr/bin/env bash
set -uo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/engineering}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
SUMMARY_FILE="${LOG_DIR}/env_check_${RUN_ID}_summary.tsv"
CHECK_SERVICES="${CHECK_SERVICES:-false}"

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"
DATABASE="${DATABASE:-low_altitude_logistics}"
MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"

mkdir -p "${LOG_DIR}"

FAILED_ITEMS=()
WARN_ITEMS=()

record_result() {
  local item="$1"
  local status="$2"
  local detail="$3"

  printf "%s\t%s\t%s\n" "${item}" "${status}" "${detail}" >> "${SUMMARY_FILE}"
  printf "[%-4s] %s - %s\n" "${status}" "${item}" "${detail}"

  if [[ "${status}" == "FAIL" ]]; then
    FAILED_ITEMS+=("${item}")
  elif [[ "${status}" == "WARN" ]]; then
    WARN_ITEMS+=("${item}")
  fi
}

check_command() {
  local command_name="$1"
  if command -v "${command_name}" >/dev/null 2>&1; then
    record_result "command:${command_name}" "PASS" "$(command -v "${command_name}")"
  else
    record_result "command:${command_name}" "FAIL" "command not found"
  fi
}

check_env_var() {
  local var_name="$1"
  local value="${!var_name:-}"
  if [[ -n "${value}" ]]; then
    record_result "env:${var_name}" "PASS" "${value}"
  else
    record_result "env:${var_name}" "FAIL" "not set"
  fi
}

check_file() {
  local file_path="$1"
  local item_name="${2:-file:${file_path}}"
  if [[ -f "${file_path}" ]]; then
    record_result "${item_name}" "PASS" "${file_path}"
  else
    record_result "${item_name}" "FAIL" "missing: ${file_path}"
  fi
}

check_dir() {
  local dir_path="$1"
  local item_name="${2:-dir:${dir_path}}"
  if [[ -d "${dir_path}" ]]; then
    record_result "${item_name}" "PASS" "${dir_path}"
  else
    record_result "${item_name}" "FAIL" "missing: ${dir_path}"
  fi
}

check_glob() {
  local pattern="$1"
  local item_name="$2"
  local matches=()

  while IFS= read -r match; do
    matches+=("${match}")
  done < <(compgen -G "${pattern}" || true)

  if [[ ${#matches[@]} -gt 0 ]]; then
    record_result "${item_name}" "PASS" "${matches[0]}"
  else
    record_result "${item_name}" "FAIL" "missing: ${pattern}"
  fi
}

run_optional_service_check() {
  local item="$1"
  shift

  if "$@" >/dev/null 2>&1; then
    record_result "service:${item}" "PASS" "service check passed"
  else
    record_result "service:${item}" "FAIL" "service check failed"
  fi
}

echo "item	status	detail" > "${SUMMARY_FILE}"
echo "[pipeline] project root: ${PROJECT_ROOT}"
echo "[pipeline] summary file: ${SUMMARY_FILE}"

check_command java
check_command hadoop
check_command hdfs
check_command yarn
check_command hive
check_command spark-submit
check_command mysql
check_command python3
check_command mvn
check_command npm
check_command curl

check_env_var JAVA_HOME
check_env_var HADOOP_HOME
check_env_var HIVE_HOME
check_env_var SPARK_HOME

if [[ -n "${HADOOP_HOME:-}" ]]; then
  check_dir "${HADOOP_HOME}/etc/hadoop" "hadoop:conf"
fi

if [[ -n "${HIVE_HOME:-}" ]]; then
  check_file "${HIVE_HOME}/conf/hive-site.xml" "hive:hive-site.xml"
  check_glob "${HIVE_HOME}/lib/mysql-connector-j-*.jar" "hive:mysql-jdbc-driver"
fi

if [[ -n "${SPARK_HOME:-}" ]]; then
  check_file "${SPARK_HOME}/conf/hive-site.xml" "spark:hive-site.xml"
fi

check_file "${PROJECT_ROOT}/data-generator/generate_all.py" "project:data-generator"
check_file "${PROJECT_ROOT}/data-generator/requirements.txt" "project:data-generator-requirements"
check_file "${PROJECT_ROOT}/scripts/hdfs/upload_raw_data.sh" "project:hdfs-upload"
check_file "${PROJECT_ROOT}/scripts/hive/run_all_hive.sh" "project:hive-run-all"
check_file "${PROJECT_ROOT}/scripts/hive/check_results_light.sh" "project:hive-check-light"
check_file "${PROJECT_ROOT}/scripts/hive/check_results_deep.sh" "project:hive-check-deep"
check_file "${PROJECT_ROOT}/scripts/pipeline/cleanup_runtime_artifacts.sh" "project:runtime-cleanup"
check_file "${PROJECT_ROOT}/scripts/pipeline/profile_small_files.sh" "project:small-file-profile"
check_file "${PROJECT_ROOT}/scripts/spark/spark_run_metrics.sh" "project:spark-run-metrics"
check_file "${PROJECT_ROOT}/scripts/spark/run_area_recommendation.sh" "project:spark-run"
check_file "${PROJECT_ROOT}/scripts/spark/run_shuffle_partition_experiment.sh" "project:spark-shuffle-experiment"
check_file "${PROJECT_ROOT}/scripts/spark/sync_ads_to_mysql.sh" "project:mysql-sync"
check_file "${PROJECT_ROOT}/scripts/mysql/check_indexes.sh" "project:mysql-index-check"
check_file "${PROJECT_ROOT}/skills/pipeline-orchestrator-skill/scripts/run.sh" "project:pipeline-orchestrator-skill"
check_file "${PROJECT_ROOT}/skills/pipeline-status-skill/scripts/run.sh" "project:pipeline-status-skill"
check_file "${PROJECT_ROOT}/skills/report-generation-skill/scripts/run.sh" "project:report-generation-skill"
check_file "${PROJECT_ROOT}/backend/pom.xml" "project:backend"
check_file "${PROJECT_ROOT}/frontend/package.json" "project:frontend"

if [[ "${CHECK_SERVICES}" == "true" || "${CHECK_SERVICES}" == "1" ]]; then
  echo "[pipeline] running service checks because CHECK_SERVICES=${CHECK_SERVICES}"
  run_optional_service_check "hdfs-root" hdfs dfs -test -d "${HDFS_ROOT}"
  run_optional_service_check "hive-metastore" hive --hiveconf hive.execution.engine=mr -e "USE ${DATABASE}; SHOW TABLES;"
  run_optional_service_check "mysql" mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}" -e "SELECT 1;"
else
  record_result "service-checks" "WARN" "skipped; set CHECK_SERVICES=true to check HDFS/Hive/MySQL"
fi

echo "[pipeline] environment check summary:"
cat "${SUMMARY_FILE}"

if [[ ${#FAILED_ITEMS[@]} -gt 0 ]]; then
  echo "[pipeline] failed items: ${FAILED_ITEMS[*]}" >&2
  exit 1
fi

if [[ ${#WARN_ITEMS[@]} -gt 0 ]]; then
  echo "[pipeline] warning items: ${WARN_ITEMS[*]}"
fi

echo "[pipeline] environment check passed."
