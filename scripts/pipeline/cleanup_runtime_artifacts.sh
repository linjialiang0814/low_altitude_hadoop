#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

DRY_RUN="${DRY_RUN:-true}"
CONFIRM_CLEANUP="${CONFIRM_CLEANUP:-false}"
KEEP_DAYS="${KEEP_DAYS:-14}"

CLEAN_OLD_LOGS="${CLEAN_OLD_LOGS:-true}"
CLEAN_PYTHON_CACHE="${CLEAN_PYTHON_CACHE:-true}"
CLEAN_HDFS_TEST_OUTPUTS="${CLEAN_HDFS_TEST_OUTPUTS:-true}"
CLEAN_MAPREDUCE_OUTPUT="${CLEAN_MAPREDUCE_OUTPUT:-false}"
CLEAN_BUILD_OUTPUTS="${CLEAN_BUILD_OUTPUTS:-false}"

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"

LOG_DIRS=(
  "${PROJECT_ROOT}/logs/engineering"
  "${PROJECT_ROOT}/logs/agentic-pipeline"
  "${PROJECT_ROOT}/logs/agentic-pipeline-status"
  "${PROJECT_ROOT}/logs/indicator-analysis"
  "${PROJECT_ROOT}/logs/report-generation"
  "${PROJECT_ROOT}/logs/performance"
)

HDFS_TEST_OUTPUTS=(
  "${HDFS_ROOT}/hadoop-test.txt"
  "/tmp/wordcount-output"
)

HDFS_MAPREDUCE_OUTPUTS=(
  "${HDFS_ROOT}/mapreduce/area_order_count"
)

BUILD_DIRS=(
  "${PROJECT_ROOT}/backend/target"
  "${PROJECT_ROOT}/hadoop-mapreduce/target"
  "${PROJECT_ROOT}/frontend/dist"
)

say() {
  echo "[cleanup-runtime] $*"
}

is_true() {
  [[ "$1" == "true" || "$1" == "1" ]]
}

guard_real_cleanup() {
  if is_true "${DRY_RUN}"; then
    return 0
  fi

  if ! is_true "${CONFIRM_CLEANUP}"; then
    say "refusing to clean because CONFIRM_CLEANUP is not true."
    say "Preview first, then use DRY_RUN=false CONFIRM_CLEANUP=true."
    exit 1
  fi
}

validate_keep_days() {
  if [[ ! "${KEEP_DAYS}" =~ ^[0-9]+$ ]]; then
    say "KEEP_DAYS must be a non-negative integer: ${KEEP_DAYS}" >&2
    exit 1
  fi
}

validate_local_path() {
  local target="$1"
  case "${target}" in
    "${PROJECT_ROOT}"/*)
      return 0
      ;;
    *)
      say "refusing local path outside project root: ${target}" >&2
      exit 1
      ;;
  esac
}

preview_or_delete_local_file() {
  local file="$1"
  validate_local_path "${file}"
  if is_true "${DRY_RUN}"; then
    say "DRY RUN: remove local file ${file}"
  else
    rm -f -- "${file}"
    say "removed local file ${file}"
  fi
}

preview_or_delete_local_dir() {
  local dir="$1"
  validate_local_path "${dir}"
  if is_true "${DRY_RUN}"; then
    say "DRY RUN: remove local directory ${dir}"
  else
    rm -rf -- "${dir}"
    say "removed local directory ${dir}"
  fi
}

preview_or_delete_hdfs_path() {
  local path="$1"
  if is_true "${DRY_RUN}"; then
    say "DRY RUN: remove HDFS path ${path}"
  else
    hdfs dfs -rm -r -f -skipTrash "${path}"
    say "removed HDFS path ${path}"
  fi
}

clean_old_logs() {
  local dir
  local file

  for dir in "${LOG_DIRS[@]}"; do
    validate_local_path "${dir}"
    if [[ ! -d "${dir}" ]]; then
      say "log directory not found, skip: ${dir}"
      continue
    fi

    while IFS= read -r -d '' file; do
      if [[ "$(basename "${file}")" == "spark_run_history.tsv" ]]; then
        continue
      fi
      preview_or_delete_local_file "${file}"
    done < <(find "${dir}" -type f -mtime "+${KEEP_DAYS}" -print0)
  done
}

clean_python_cache() {
  local dir
  local file

  while IFS= read -r -d '' dir; do
    preview_or_delete_local_dir "${dir}"
  done < <(find "${PROJECT_ROOT}" -type d -name "__pycache__" -print0)

  while IFS= read -r -d '' file; do
    preview_or_delete_local_file "${file}"
  done < <(find "${PROJECT_ROOT}" -type f \( -name "*.pyc" -o -name "*.pyo" \) -not -path "*/__pycache__/*" -print0)
}

clean_hdfs_test_outputs() {
  local path
  if ! command -v hdfs >/dev/null 2>&1; then
    say "hdfs command not found, skip HDFS cleanup."
    return 0
  fi

  for path in "${HDFS_TEST_OUTPUTS[@]}"; do
    if hdfs dfs -test -e "${path}" 2>/dev/null; then
      preview_or_delete_hdfs_path "${path}"
    else
      say "HDFS test output not found, skip: ${path}"
    fi
  done
}

clean_mapreduce_output() {
  local path
  if ! command -v hdfs >/dev/null 2>&1; then
    say "hdfs command not found, skip MapReduce output cleanup."
    return 0
  fi

  for path in "${HDFS_MAPREDUCE_OUTPUTS[@]}"; do
    if hdfs dfs -test -e "${path}" 2>/dev/null; then
      preview_or_delete_hdfs_path "${path}"
    else
      say "MapReduce output not found, skip: ${path}"
    fi
  done
}

clean_build_outputs() {
  local dir
  for dir in "${BUILD_DIRS[@]}"; do
    if [[ -d "${dir}" ]]; then
      preview_or_delete_local_dir "${dir}"
    else
      say "build output not found, skip: ${dir}"
    fi
  done
}

validate_keep_days
guard_real_cleanup

say "project root: ${PROJECT_ROOT}"
say "dry run: ${DRY_RUN}"
say "keep days: ${KEEP_DAYS}"
say "HDFS root: ${HDFS_ROOT}"
say "YARN/Hadoop staging directories are intentionally excluded."
say "Hive warehouse data and MySQL result data are intentionally excluded."

if is_true "${CLEAN_OLD_LOGS}"; then
  clean_old_logs
fi

if is_true "${CLEAN_PYTHON_CACHE}"; then
  clean_python_cache
fi

if is_true "${CLEAN_HDFS_TEST_OUTPUTS}"; then
  clean_hdfs_test_outputs
fi

if is_true "${CLEAN_MAPREDUCE_OUTPUT}"; then
  clean_mapreduce_output
fi

if is_true "${CLEAN_BUILD_OUTPUTS}"; then
  clean_build_outputs
fi

say "cleanup flow completed."
if is_true "${DRY_RUN}"; then
  say "This was a preview. Re-run with DRY_RUN=false CONFIRM_CLEANUP=true to execute."
fi
