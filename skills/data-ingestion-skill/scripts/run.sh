#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
LOCAL_RAW_DIR="${LOCAL_RAW_DIR:-${PROJECT_ROOT}/data-samples/raw}"
HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"

export LOCAL_RAW_DIR
export HDFS_ROOT

echo "[data-ingestion-skill] project root: ${PROJECT_ROOT}"
echo "[data-ingestion-skill] local raw dir: ${LOCAL_RAW_DIR}"
echo "[data-ingestion-skill] HDFS root: ${HDFS_ROOT}"

bash "${PROJECT_ROOT}/scripts/hdfs/init_hdfs_dirs.sh"
bash "${PROJECT_ROOT}/scripts/hdfs/upload_raw_data.sh"
bash "${PROJECT_ROOT}/scripts/hdfs/list_ods_data.sh"

echo "[data-ingestion-skill] completed."
