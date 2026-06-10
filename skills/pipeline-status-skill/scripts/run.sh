#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
STATUS_CHECKS="${STATUS_CHECKS:-hdfs,hive,spark,mysql,backend}"
STATUS_STRICT="${STATUS_STRICT:-true}"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/agentic-pipeline-status}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
SUMMARY_FILE="${LOG_DIR}/status_${RUN_ID}_summary.tsv"
REPORT_FILE="${LOG_DIR}/status_${RUN_ID}_report.md"

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"
DATABASE="${DATABASE:-low_altitude_logistics}"
DT="${DT:-}"
MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"
BASE_URL="${BASE_URL:-http://localhost:8081}"

mkdir -p "${LOG_DIR}"

trim_value() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  echo "${value}"
}

log_path_for_check() {
  local check_name="$1"
  echo "${LOG_DIR}/status_${RUN_ID}_${check_name}.log"
}

run_check() {
  local check_name="$1"
  local check_function="$2"
  local log_file
  local start_epoch
  local end_epoch
  local duration
  local status

  log_file="$(log_path_for_check "${check_name}")"
  start_epoch="$(date +%s)"

  echo "============================================================" | tee "${log_file}"
  echo "[pipeline-status-skill] check '${check_name}' started at $(date '+%F %T')" | tee -a "${log_file}"
  echo "============================================================" | tee -a "${log_file}"

  if "${check_function}" >> "${log_file}" 2>&1; then
    status="PASS"
  else
    status="FAIL"
  fi

  end_epoch="$(date +%s)"
  duration=$((end_epoch - start_epoch))
  printf "%s\t%s\t%s\t%s\n" "${check_name}" "${status}" "${duration}" "${log_file}" >> "${SUMMARY_FILE}"
  echo "[pipeline-status-skill] check '${check_name}' finished with ${status} in ${duration}s" | tee -a "${log_file}"

  if [[ "${status}" == "FAIL" ]]; then
    FAILED_CHECKS+=("${check_name}")
  fi
}

check_hdfs() {
  command -v hdfs >/dev/null || return 1
  hdfs dfs -test -d "${HDFS_ROOT}" || return 1
  hdfs dfs -test -d "${HDFS_ROOT}/ods" || return 1

  local required_paths=(
    "${HDFS_ROOT}/ods/dim_area"
    "${HDFS_ROOT}/ods/uav_route"
    "${HDFS_ROOT}/ods/traffic_flow"
    "${HDFS_ROOT}/ods/delivery_order"
    "${HDFS_ROOT}/ods/weather"
    "${HDFS_ROOT}/ods/airspace_control"
    "${HDFS_ROOT}/ods/uav_flight_record"
  )

  for path in "${required_paths[@]}"; do
    echo "Checking HDFS path: ${path}"
    hdfs dfs -test -e "${path}" || return 1
  done

  echo "HDFS root listing:"
  hdfs dfs -ls "${HDFS_ROOT}" || return 1
  echo "ODS table listing:"
  hdfs dfs -ls "${HDFS_ROOT}/ods" || return 1
}

check_hive() {
  command -v hive >/dev/null || return 1
  hive --hiveconf hive.execution.engine=mr -e "
USE ${DATABASE};
SELECT 'ods_dim_area' AS table_name, COUNT(*) AS row_count FROM ods_dim_area;
SELECT 'ods_delivery_order' AS table_name, COUNT(*) AS row_count FROM ods_delivery_order;
SELECT 'ods_airspace_control' AS table_name, COUNT(*) AS row_count FROM ods_airspace_control;
SELECT 'ods_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM ods_uav_flight_record;
SELECT 'dwd_delivery_order' AS table_name, COUNT(*) AS row_count FROM dwd_delivery_order;
SELECT 'dwd_airspace_control' AS table_name, COUNT(*) AS row_count FROM dwd_airspace_control;
SELECT 'dwd_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM dwd_uav_flight_record;
SELECT 'dwd_data_quality_report' AS table_name, COUNT(*) AS row_count FROM dwd_data_quality_report;
SELECT 'dwd_data_quality_summary' AS table_name, COUNT(*) AS row_count FROM dwd_data_quality_summary;
SELECT 'dws_area_day_stats' AS table_name, COUNT(*) AS row_count FROM dws_area_day_stats;
SELECT 'dws_route_day_stats' AS table_name, COUNT(*) AS row_count FROM dws_route_day_stats;
SELECT 'dws_area_time_slot_stats' AS table_name, COUNT(*) AS row_count FROM dws_area_time_slot_stats;
SELECT 'ads_area_recommendation' AS table_name, COUNT(*) AS row_count FROM ads_area_recommendation;
SELECT 'ads_route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM ads_route_efficiency_rank;
SELECT
  table_name,
  dt,
  quality_status,
  abnormal_rule_count,
  high_abnormal_rule_count,
  total_abnormal_count,
  max_abnormal_rate
FROM dwd_data_quality_summary
ORDER BY
  CASE quality_status WHEN 'blocked' THEN 1 WHEN 'warning' THEN 2 ELSE 3 END,
  table_name,
  dt
LIMIT 20;
" || return 1
}

check_spark() {
  command -v hive >/dev/null || return 1

  local where_clause=""
  if [[ -n "${DT}" ]]; then
    where_clause="WHERE dt = '${DT}'"
    echo "Checking Spark ADS tables for dt=${DT}"
  else
    echo "Checking Spark ADS tables for all dates"
  fi

  hive --hiveconf hive.execution.engine=mr -e "
USE ${DATABASE};
SHOW TABLES LIKE 'spark_ads_*';
SELECT 'spark_ads_area_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_recommendation ${where_clause};
SELECT 'spark_ads_area_time_slot_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_time_slot_recommendation ${where_clause};
SELECT 'spark_ads_delivery_mode_compare' AS table_name, COUNT(*) AS row_count FROM spark_ads_delivery_mode_compare ${where_clause};
SELECT 'spark_ads_route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM spark_ads_route_efficiency_rank ${where_clause};
SELECT 'spark_ads_area_overall_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_overall_recommendation;
SELECT
  dt,
  area_id,
  area_name,
  order_count,
  area_recommend_score,
  recommend_level
FROM spark_ads_area_recommendation
${where_clause}
ORDER BY area_recommend_score DESC, dt DESC
LIMIT 10;
" || return 1
}

check_mysql() {
  command -v mysql >/dev/null || return 1
  mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}" -e "
SELECT 'area_recommendation' AS table_name, COUNT(*) AS row_count FROM area_recommendation;
SELECT 'area_overall_recommendation' AS table_name, COUNT(*) AS row_count FROM area_overall_recommendation;
SELECT 'area_time_slot_recommendation' AS table_name, COUNT(*) AS row_count FROM area_time_slot_recommendation;
SELECT 'map_area_node' AS table_name, COUNT(*) AS row_count FROM map_area_node;
SELECT 'map_route_edge' AS table_name, COUNT(*) AS row_count FROM map_route_edge;
SELECT 'delivery_mode_compare' AS table_name, COUNT(*) AS row_count FROM delivery_mode_compare;
SELECT 'route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM route_efficiency_rank;
" || return 1
}

check_backend() {
  command -v curl >/dev/null || return 1

  local endpoints=(
    "/api/health"
    "/api/overview"
    "/api/areas/recommendation?limit=3"
    "/api/areas/overall-recommendation?limit=3"
    "/api/areas/time-slot-recommendation?limit=3"
    "/api/routes/efficiency?limit=3"
    "/api/map/areas"
    "/api/map/routes"
  )

  for endpoint in "${endpoints[@]}"; do
    local url="${BASE_URL}${endpoint}"
    echo "Checking backend endpoint: ${url}"
    curl --fail --silent --show-error --max-time 10 "${url}" >/dev/null || return 1
  done
}

check_storage() {
  bash "${PROJECT_ROOT}/scripts/hive/check_storage_format.sh" || return 1
}

check_yarn() {
  command -v yarn >/dev/null || return 1
  yarn application -list || return 1
}

function_for_check() {
  local check_name="$1"
  case "${check_name}" in
    hdfs) echo "check_hdfs" ;;
    hive) echo "check_hive" ;;
    spark) echo "check_spark" ;;
    mysql) echo "check_mysql" ;;
    backend) echo "check_backend" ;;
    storage) echo "check_storage" ;;
    yarn) echo "check_yarn" ;;
    *)
      echo "Unsupported status check: ${check_name}" >&2
      echo "Supported checks: hdfs, hive, spark, mysql, backend, storage, yarn" >&2
      exit 1
      ;;
  esac
}

FAILED_CHECKS=()

echo "check	status	duration_seconds	log_file" > "${SUMMARY_FILE}"
cat > "${REPORT_FILE}" <<REPORT
# Pipeline Status Report

- Run ID: ${RUN_ID}
- Project root: ${PROJECT_ROOT}
- Checks: ${STATUS_CHECKS}
- HDFS root: ${HDFS_ROOT}
- Hive database: ${DATABASE}
- MySQL database: ${MYSQL_DATABASE}
- Backend URL: ${BASE_URL}

REPORT

echo "[pipeline-status-skill] project root: ${PROJECT_ROOT}"
echo "[pipeline-status-skill] checks: ${STATUS_CHECKS}"
echo "[pipeline-status-skill] summary file: ${SUMMARY_FILE}"
echo "[pipeline-status-skill] report file: ${REPORT_FILE}"

IFS=',' read -r -a CHECKS <<< "${STATUS_CHECKS}"
for raw_check in "${CHECKS[@]}"; do
  check_name="$(trim_value "${raw_check}")"
  if [[ -z "${check_name}" ]]; then
    continue
  fi
  check_function="$(function_for_check "${check_name}")"
  run_check "${check_name}" "${check_function}"
done

{
  echo "## Summary"
  echo
  echo "| Check | Status | Duration Seconds | Log |"
  echo "| --- | --- | --- | --- |"
  tail -n +2 "${SUMMARY_FILE}" | while IFS=$'\t' read -r check status duration log_file; do
    echo "| ${check} | ${status} | ${duration} | ${log_file} |"
  done
} >> "${REPORT_FILE}"

echo "[pipeline-status-skill] summary:"
cat "${SUMMARY_FILE}"

if [[ ${#FAILED_CHECKS[@]} -gt 0 ]]; then
  echo "[pipeline-status-skill] failed checks: ${FAILED_CHECKS[*]}" >&2
  if [[ "${STATUS_STRICT}" == "true" || "${STATUS_STRICT}" == "1" ]]; then
    exit 1
  fi
fi

echo "[pipeline-status-skill] all requested checks completed."
