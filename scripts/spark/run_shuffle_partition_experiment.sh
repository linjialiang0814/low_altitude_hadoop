#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN_SCRIPT="${PROJECT_ROOT}/scripts/spark/run_area_recommendation.sh"

EXPERIMENT_ID="${EXPERIMENT_ID:-shuffle_partitions_$(date +%Y%m%d_%H%M%S)}"
PARTITIONS="${PARTITIONS:-4,8,16}"
REPEAT="${REPEAT:-1}"
SET_DEFAULT_PARALLELISM_TO_SHUFFLE="${SET_DEFAULT_PARALLELISM_TO_SHUFFLE:-true}"
EXPERIMENT_LOG_DIR="${EXPERIMENT_LOG_DIR:-${PROJECT_ROOT}/logs/performance/spark-experiments}"
SPARK_METRICS_LOG_DIR="${SPARK_METRICS_LOG_DIR:-${PROJECT_ROOT}/logs/performance/spark-runs}"

RESULT_FILE="${EXPERIMENT_LOG_DIR}/${EXPERIMENT_ID}_results.tsv"
REPORT_FILE="${EXPERIMENT_LOG_DIR}/${EXPERIMENT_ID}.md"

mkdir -p "${EXPERIMENT_LOG_DIR}"

trim_value() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  echo "${value}"
}

is_positive_int() {
  [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

append_summary_row() {
  local summary_file="$1"
  local experiment_id="$2"
  local repeat_index="$3"

  if [[ ! -f "${summary_file}" ]]; then
    echo "WARN: summary file not found: ${summary_file}" >&2
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
      "${experiment_id}" \
      "${repeat_index}" \
      "${SPARK_SQL_SHUFFLE_PARTITIONS}" \
      "${SPARK_DEFAULT_PARALLELISM:-}" \
      "${RUN_ID}" \
      "MISSING_SUMMARY" \
      "" \
      "" \
      "" \
      "${DT:-ALL}" \
      "${SPARK_MASTER:-yarn}" \
      "${SPARK_DEPLOY_MODE:-client}" \
      "${SPARK_DRIVER_MEMORY:-1g}" \
      "${SPARK_EXECUTOR_MEMORY:-1g}" \
      "${SPARK_EXECUTOR_CORES:-1}" \
      "${SPARK_NUM_EXECUTORS:-1}" \
      "${SPARK_ADAPTIVE_ENABLED:-true}" \
      "" >> "${RESULT_FILE}"
    return 0
  fi

  tail -n +2 "${summary_file}" | while IFS=$'\t' read -r job_name run_id status started_at finished_at duration_seconds dt master deploy_mode driver_memory executor_memory executor_cores num_executors shuffle_partitions default_parallelism adaptive_enabled log_file; do
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
      "${experiment_id}" \
      "${repeat_index}" \
      "${shuffle_partitions}" \
      "${default_parallelism}" \
      "${run_id}" \
      "${status}" \
      "${started_at}" \
      "${finished_at}" \
      "${duration_seconds}" \
      "${dt}" \
      "${master}" \
      "${deploy_mode}" \
      "${driver_memory}" \
      "${executor_memory}" \
      "${executor_cores}" \
      "${num_executors}" \
      "${adaptive_enabled}" \
      "${log_file}" >> "${RESULT_FILE}"
  done
}

write_report() {
  {
    echo "# Spark Shuffle Partition Experiment"
    echo
    echo "- Experiment ID: ${EXPERIMENT_ID}"
    echo "- Project root: ${PROJECT_ROOT}"
    echo "- Partitions: ${PARTITIONS}"
    echo "- Repeat: ${REPEAT}"
    echo "- DT: ${DT:-ALL}"
    echo "- Set default parallelism to shuffle: ${SET_DEFAULT_PARALLELISM_TO_SHUFFLE}"
    echo "- Result file: ${RESULT_FILE}"
    echo "- Generated at: $(date '+%F %T')"
    echo
    echo "## Raw Results"
    echo
    echo "| experiment_id | repeat | shuffle_partitions | default_parallelism | run_id | status | started_at | finished_at | duration_seconds | dt | master | deploy_mode | driver_memory | executor_memory | executor_cores | num_executors | adaptive_enabled | log_file |"
    echo "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"
    tail -n +2 "${RESULT_FILE}" | awk -F '\t' '{
      printf "|"
      for (i = 1; i <= NF; i++) {
        printf " %s |", $i
      }
      printf "\n"
    }'
    echo
    echo "## Summary By Shuffle Partitions"
    echo
    echo "| shuffle_partitions | successful_runs | avg_duration_seconds | min_duration_seconds | max_duration_seconds |"
    echo "| --- | --- | --- | --- | --- |"
    tail -n +2 "${RESULT_FILE}" | awk -F '\t' '
      $6 == "SUCCESS" && $9 ~ /^[0-9]+$/ {
        key = $3
        count[key] += 1
        sum[key] += $9
        if (!(key in min) || $9 < min[key]) min[key] = $9
        if (!(key in max) || $9 > max[key]) max[key] = $9
      }
      END {
        for (key in count) {
          printf "| %s | %d | %.2f | %d | %d |\n", key, count[key], sum[key] / count[key], min[key], max[key]
        }
      }
    ' | sort -t '|' -k2,2n
    echo
    echo "## Interpretation"
    echo
    echo "- Prefer the lowest stable duration, but ignore tiny differences under normal WSL noise."
    echo "- For the current small demo dataset, lower shuffle partitions often perform as well as or better than higher values because fewer small tasks are launched."
    echo "- If all durations are close, keep the current default \`8\` for readability and future growth."
  } > "${REPORT_FILE}"
}

if [[ ! -f "${RUN_SCRIPT}" ]]; then
  echo "Spark run script not found: ${RUN_SCRIPT}" >&2
  exit 1
fi

if ! is_positive_int "${REPEAT}"; then
  echo "REPEAT must be a positive integer: ${REPEAT}" >&2
  exit 1
fi

echo "experiment_id	repeat	shuffle_partitions	default_parallelism	run_id	status	started_at	finished_at	duration_seconds	dt	master	deploy_mode	driver_memory	executor_memory	executor_cores	num_executors	adaptive_enabled	log_file" > "${RESULT_FILE}"

echo "[shuffle-experiment] experiment id: ${EXPERIMENT_ID}"
echo "[shuffle-experiment] partitions: ${PARTITIONS}"
echo "[shuffle-experiment] repeat: ${REPEAT}"
echo "[shuffle-experiment] result file: ${RESULT_FILE}"
echo "[shuffle-experiment] report file: ${REPORT_FILE}"

IFS=',' read -r -a PARTITION_ARRAY <<< "${PARTITIONS}"
for raw_partition in "${PARTITION_ARRAY[@]}"; do
  partition="$(trim_value "${raw_partition}")"
  if [[ -z "${partition}" ]]; then
    continue
  fi
  if ! is_positive_int "${partition}"; then
    echo "Invalid shuffle partition value: ${partition}" >&2
    exit 1
  fi

  for repeat_index in $(seq 1 "${REPEAT}"); do
    export RUN_ID="${EXPERIMENT_ID}_shuffle${partition}_rep${repeat_index}"
    export SPARK_SQL_SHUFFLE_PARTITIONS="${partition}"
    export SPARK_METRICS_LOG_DIR

    if [[ "${SET_DEFAULT_PARALLELISM_TO_SHUFFLE}" == "true" || "${SET_DEFAULT_PARALLELISM_TO_SHUFFLE}" == "1" ]]; then
      export SPARK_DEFAULT_PARALLELISM="${partition}"
    fi

    summary_file="${SPARK_METRICS_LOG_DIR}/area_recommendation_${RUN_ID}_summary.tsv"

    echo "============================================================"
    echo "[shuffle-experiment] run_id=${RUN_ID}"
    echo "[shuffle-experiment] shuffle_partitions=${SPARK_SQL_SHUFFLE_PARTITIONS}"
    echo "[shuffle-experiment] default_parallelism=${SPARK_DEFAULT_PARALLELISM:-}"
    echo "============================================================"

    if bash "${RUN_SCRIPT}"; then
      append_summary_row "${summary_file}" "${EXPERIMENT_ID}" "${repeat_index}"
    else
      append_summary_row "${summary_file}" "${EXPERIMENT_ID}" "${repeat_index}"
      write_report
      echo "[shuffle-experiment] failed. Report written to: ${REPORT_FILE}" >&2
      exit 1
    fi
  done
done

write_report

echo "[shuffle-experiment] completed."
echo "[shuffle-experiment] result file: ${RESULT_FILE}"
echo "[shuffle-experiment] report file: ${REPORT_FILE}"
