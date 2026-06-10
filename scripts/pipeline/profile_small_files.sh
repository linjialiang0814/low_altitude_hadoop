#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/performance}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
SUMMARY_FILE="${LOG_DIR}/small_files_${RUN_ID}_summary.tsv"
PARTITION_FILE="${LOG_DIR}/small_files_${RUN_ID}_partitions.tsv"
REPORT_FILE="${LOG_DIR}/small_files_${RUN_ID}.md"

DATABASE="${DATABASE:-low_altitude_logistics}"
WAREHOUSE_ROOT="${WAREHOUSE_ROOT:-/user/hive/warehouse/${DATABASE}.db}"
SMALL_FILE_BYTES="${SMALL_FILE_BYTES:-16777216}"
MIN_FILES_FOR_COMPACTION="${MIN_FILES_FOR_COMPACTION:-50}"
PARTITION_FILE_WARN_THRESHOLD="${PARTITION_FILE_WARN_THRESHOLD:-4}"

TABLES="${TABLES:-dwd_dim_area,dwd_uav_route,dwd_traffic_flow,dwd_delivery_order,dwd_weather,dwd_airspace_control,dwd_uav_flight_record,dwd_data_quality_report,dwd_data_quality_summary,dws_area_day_stats,dws_route_day_stats,dws_airspace_control_day_stats,dws_area_time_slot_stats,dws_airspace_control_time_slot_stats,ads_area_recommendation,ads_delivery_mode_compare,ads_route_efficiency_rank,spark_ads_area_recommendation,spark_ads_area_time_slot_recommendation,spark_ads_delivery_mode_compare,spark_ads_route_efficiency_rank,spark_ads_area_overall_recommendation}"

mkdir -p "${LOG_DIR}"

say() {
  echo "[small-files] $*"
}

human_bytes() {
  local bytes="$1"
  awk -v bytes="${bytes}" '
    function human(x) {
      split("B KB MB GB TB", unit, " ")
      i = 1
      while (x >= 1024 && i < 5) {
        x = x / 1024
        i++
      }
      if (i == 1) {
        return sprintf("%d%s", x, unit[i])
      }
      return sprintf("%.2f%s", x, unit[i])
    }
    BEGIN { print human(bytes + 0) }
  '
}

avg_bytes() {
  local bytes="$1"
  local files="$2"
  bytes="$(numeric_or_zero "${bytes}")"
  files="$(numeric_or_zero "${files}")"
  if [[ "${files}" -eq 0 ]]; then
    echo 0
  else
    echo $((bytes / files))
  fi
}

risk_level() {
  local files="$1"
  local avg="$2"
  local max_partition_files="$3"
  files="$(numeric_or_zero "${files}")"
  avg="$(numeric_or_zero "${avg}")"
  max_partition_files="$(numeric_or_zero "${max_partition_files}")"

  if [[ "${files}" -ge "${MIN_FILES_FOR_COMPACTION}" && "${avg}" -lt "${SMALL_FILE_BYTES}" ]]; then
    echo "high"
  elif [[ "${max_partition_files}" -gt "${PARTITION_FILE_WARN_THRESHOLD}" ]]; then
    echo "medium"
  elif [[ "${files}" -gt 0 && "${avg}" -lt "${SMALL_FILE_BYTES}" ]]; then
    echo "observe"
  else
    echo "low"
  fi
}

recommendation_for() {
  local risk="$1"
  local files="$2"

  case "${risk}" in
    high)
      echo "consider_compaction"
      ;;
    medium)
      echo "watch_partition_files"
      ;;
    observe)
      if [[ "${files}" -lt "${MIN_FILES_FOR_COMPACTION}" ]]; then
        echo "no_compaction_now_demo_scale"
      else
        echo "watch_average_file_size"
      fi
      ;;
    *)
      echo "healthy"
      ;;
  esac
}

count_path() {
  local path="$1"
  hdfs dfs -count "${path}" 2>/dev/null | awk '{print $(NF-3) "\t" $(NF-2) "\t" $(NF-1)}'
}

numeric_or_zero() {
  local value="${1:-0}"
  if [[ "${value}" =~ ^[0-9]+$ ]]; then
    echo "${value}"
  else
    echo 0
  fi
}

list_partitions() {
  local table_path="$1"
  hdfs dfs -ls "${table_path}" 2>/dev/null | awk '$1 ~ /^d/ && $NF ~ /\/dt=/ {print $NF}'
}

table_exists() {
  local path="$1"
  hdfs dfs -test -d "${path}" 2>/dev/null
}

write_markdown_table() {
  local tsv_file="$1"
  local columns="$2"

  if [[ ! -s "${tsv_file}" ]]; then
    echo "_No data available._"
    return 0
  fi

  awk -F '\t' -v columns="${columns}" '
    BEGIN {
      split(columns, names, ",")
      printf "|"
      for (i = 1; i <= length(names); i++) {
        printf " %s |", names[i]
      }
      printf "\n|"
      for (i = 1; i <= length(names); i++) {
        printf " --- |"
      }
      printf "\n"
    }
    NR > 1 {
      printf "|"
      for (i = 1; i <= NF; i++) {
        printf " %s |", $i
      }
      printf "\n"
    }
  ' "${tsv_file}"
}

if ! command -v hdfs >/dev/null 2>&1; then
  say "hdfs command not found." >&2
  exit 1
fi

echo "table	path	dir_count	file_count	total_bytes	total_size	avg_file_bytes	avg_file_size	max_partition_files	risk	recommendation" > "${SUMMARY_FILE}"
echo "table	partition	path	dir_count	file_count	total_bytes	total_size	avg_file_bytes	avg_file_size	risk	recommendation" > "${PARTITION_FILE}"

say "project root: ${PROJECT_ROOT}"
say "warehouse root: ${WAREHOUSE_ROOT}"
say "summary file: ${SUMMARY_FILE}"
say "partition file: ${PARTITION_FILE}"
say "report file: ${REPORT_FILE}"

IFS=',' read -r -a TABLE_ARRAY <<< "${TABLES}"
for raw_table in "${TABLE_ARRAY[@]}"; do
  table="$(echo "${raw_table}" | xargs)"
  if [[ -z "${table}" ]]; then
    continue
  fi

  table_path="${WAREHOUSE_ROOT}/${table}"
  if ! table_exists "${table_path}"; then
    say "table path not found, skip: ${table_path}"
    continue
  fi

  count_result="$(count_path "${table_path}")"
  dir_count="$(echo "${count_result}" | cut -f1)"
  file_count="$(echo "${count_result}" | cut -f2)"
  total_bytes="$(echo "${count_result}" | cut -f3)"
  dir_count="$(numeric_or_zero "${dir_count}")"
  file_count="$(numeric_or_zero "${file_count}")"
  total_bytes="$(numeric_or_zero "${total_bytes}")"
  avg="$(avg_bytes "${total_bytes}" "${file_count}")"
  total_human="$(human_bytes "${total_bytes}")"
  avg_human="$(human_bytes "${avg}")"
  max_partition_files=0

  while IFS= read -r partition_path; do
    [[ -z "${partition_path}" ]] && continue
    partition_name="$(basename "${partition_path}")"
    partition_count_result="$(count_path "${partition_path}")"
    partition_dir_count="$(echo "${partition_count_result}" | cut -f1)"
    partition_file_count="$(echo "${partition_count_result}" | cut -f2)"
    partition_total_bytes="$(echo "${partition_count_result}" | cut -f3)"
    partition_dir_count="$(numeric_or_zero "${partition_dir_count}")"
    partition_file_count="$(numeric_or_zero "${partition_file_count}")"
    partition_total_bytes="$(numeric_or_zero "${partition_total_bytes}")"
    partition_avg="$(avg_bytes "${partition_total_bytes}" "${partition_file_count}")"
    partition_total_human="$(human_bytes "${partition_total_bytes}")"
    partition_avg_human="$(human_bytes "${partition_avg}")"
    partition_risk="$(risk_level "${partition_file_count}" "${partition_avg}" "${partition_file_count}")"
    partition_recommendation="$(recommendation_for "${partition_risk}" "${partition_file_count}")"

    if [[ "${partition_file_count}" -gt "${max_partition_files}" ]]; then
      max_partition_files="${partition_file_count}"
    fi

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
      "${table}" \
      "${partition_name}" \
      "${partition_path}" \
      "${partition_dir_count}" \
      "${partition_file_count}" \
      "${partition_total_bytes}" \
      "${partition_total_human}" \
      "${partition_avg}" \
      "${partition_avg_human}" \
      "${partition_risk}" \
      "${partition_recommendation}" >> "${PARTITION_FILE}"
  done < <(list_partitions "${table_path}")

  table_risk="$(risk_level "${file_count}" "${avg}" "${max_partition_files}")"
  table_recommendation="$(recommendation_for "${table_risk}" "${file_count}")"

  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "${table}" \
    "${table_path}" \
    "${dir_count}" \
    "${file_count}" \
    "${total_bytes}" \
    "${total_human}" \
    "${avg}" \
    "${avg_human}" \
    "${max_partition_files}" \
    "${table_risk}" \
    "${table_recommendation}" >> "${SUMMARY_FILE}"
done

{
  echo "# Step11.2 Small File Profile"
  echo
  echo "- Run ID: ${RUN_ID}"
  echo "- Project root: ${PROJECT_ROOT}"
  echo "- Hive database: ${DATABASE}"
  echo "- Warehouse root: ${WAREHOUSE_ROOT}"
  echo "- Small file threshold: $(human_bytes "${SMALL_FILE_BYTES}")"
  echo "- Min files for compaction: ${MIN_FILES_FOR_COMPACTION}"
  echo "- Partition file warning threshold: ${PARTITION_FILE_WARN_THRESHOLD}"
  echo "- Generated at: $(date '+%F %T')"
  echo
  echo "## Table Summary"
  echo
  write_markdown_table "${SUMMARY_FILE}" "table,path,dir_count,file_count,total_bytes,total_size,avg_file_bytes,avg_file_size,max_partition_files,risk,recommendation"
  echo
  echo "## Partition Summary"
  echo
  write_markdown_table "${PARTITION_FILE}" "table,partition,path,dir_count,file_count,total_bytes,total_size,avg_file_bytes,avg_file_size,risk,recommendation"
  echo
  echo "## Interpretation"
  echo
  echo "- \`observe\` means the average file size is small, but the file count is still low enough that compaction is not recommended yet."
  echo "- \`medium\` means at least one partition has more files than the warning threshold."
  echo "- \`high\` means the table has enough small files to consider compaction."
  echo "- For the current demo scale, prefer observation and safe cleanup before adding compaction jobs."
} > "${REPORT_FILE}"

say "small file profile completed."
