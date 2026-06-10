#!/usr/bin/env bash

run_spark_with_metrics() {
  local job_name="$1"
  shift

  local metrics_log_dir="${SPARK_METRICS_LOG_DIR:-${PROJECT_ROOT}/logs/performance/spark-runs}"
  local run_id="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
  local log_file="${metrics_log_dir}/${job_name}_${run_id}.log"
  local summary_file="${metrics_log_dir}/${job_name}_${run_id}_summary.tsv"
  local history_file="${metrics_log_dir}/spark_run_history.tsv"
  local started_at
  local finished_at
  local start_epoch
  local end_epoch
  local duration_seconds
  local status

  mkdir -p "${metrics_log_dir}"
  started_at="$(date '+%F %T')"
  start_epoch="$(date +%s)"

  {
    echo "[spark-metrics] job_name=${job_name}"
    echo "[spark-metrics] run_id=${run_id}"
    echo "[spark-metrics] started_at=${started_at}"
    echo "[spark-metrics] database=${DATABASE:-}"
    echo "[spark-metrics] dt=${DT:-ALL}"
    echo "[spark-metrics] master=${MASTER:-}"
    echo "[spark-metrics] deploy_mode=${DEPLOY_MODE:-}"
    echo "[spark-metrics] driver_memory=${DRIVER_MEMORY:-}"
    echo "[spark-metrics] executor_memory=${EXECUTOR_MEMORY:-}"
    echo "[spark-metrics] executor_cores=${EXECUTOR_CORES:-}"
    echo "[spark-metrics] num_executors=${NUM_EXECUTORS:-}"
    echo "[spark-metrics] shuffle_partitions=${SHUFFLE_PARTITIONS:-}"
    echo "[spark-metrics] default_parallelism=${DEFAULT_PARALLELISM:-}"
    echo "[spark-metrics] adaptive_enabled=${ADAPTIVE_ENABLED:-}"
    echo "============================================================"
  } | tee "${log_file}"

  if "$@" 2>&1 | tee -a "${log_file}"; then
    status="SUCCESS"
  else
    status="FAILED"
  fi

  finished_at="$(date '+%F %T')"
  end_epoch="$(date +%s)"
  duration_seconds=$((end_epoch - start_epoch))

  {
    echo "============================================================"
    echo "[spark-metrics] finished_at=${finished_at}"
    echo "[spark-metrics] status=${status}"
    echo "[spark-metrics] duration_seconds=${duration_seconds}"
    echo "[spark-metrics] log_file=${log_file}"
    echo "[spark-metrics] summary_file=${summary_file}"
  } | tee -a "${log_file}"

  {
    echo "job_name	run_id	status	started_at	finished_at	duration_seconds	dt	master	deploy_mode	driver_memory	executor_memory	executor_cores	num_executors	shuffle_partitions	default_parallelism	adaptive_enabled	log_file"
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
      "${job_name}" \
      "${run_id}" \
      "${status}" \
      "${started_at}" \
      "${finished_at}" \
      "${duration_seconds}" \
      "${DT:-ALL}" \
      "${MASTER:-}" \
      "${DEPLOY_MODE:-}" \
      "${DRIVER_MEMORY:-}" \
      "${EXECUTOR_MEMORY:-}" \
      "${EXECUTOR_CORES:-}" \
      "${NUM_EXECUTORS:-}" \
      "${SHUFFLE_PARTITIONS:-}" \
      "${DEFAULT_PARALLELISM:-}" \
      "${ADAPTIVE_ENABLED:-}" \
      "${log_file}"
  } > "${summary_file}"

  if [[ ! -f "${history_file}" ]]; then
    echo "job_name	run_id	status	started_at	finished_at	duration_seconds	dt	master	deploy_mode	driver_memory	executor_memory	executor_cores	num_executors	shuffle_partitions	default_parallelism	adaptive_enabled	log_file" > "${history_file}"
  fi

  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "${job_name}" \
    "${run_id}" \
    "${status}" \
    "${started_at}" \
    "${finished_at}" \
    "${duration_seconds}" \
    "${DT:-ALL}" \
    "${MASTER:-}" \
    "${DEPLOY_MODE:-}" \
    "${DRIVER_MEMORY:-}" \
    "${EXECUTOR_MEMORY:-}" \
    "${EXECUTOR_CORES:-}" \
    "${NUM_EXECUTORS:-}" \
    "${SHUFFLE_PARTITIONS:-}" \
    "${DEFAULT_PARALLELISM:-}" \
    "${ADAPTIVE_ENABLED:-}" \
    "${log_file}" >> "${history_file}"

  if [[ "${status}" != "SUCCESS" ]]; then
    return 1
  fi
}
