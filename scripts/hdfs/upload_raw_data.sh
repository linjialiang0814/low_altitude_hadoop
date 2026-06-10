#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOCAL_RAW_DIR="${LOCAL_RAW_DIR:-${PROJECT_ROOT}/data-samples/raw}"
HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

require_file() {
  local file_path="$1"
  if [[ ! -f "${file_path}" ]]; then
    echo "Required file not found: ${file_path}" >&2
    exit 1
  fi
}

upload_dimension_table() {
  local table_name="$1"
  local local_file="${LOCAL_RAW_DIR}/${table_name}.csv"
  local hdfs_dir="${HDFS_ROOT}/ods/${table_name}"

  require_file "${local_file}"
  hdfs dfs -mkdir -p "${hdfs_dir}"
  hdfs dfs -put -f "${local_file}" "${hdfs_dir}/${table_name}.csv"
  echo "Uploaded dimension table: ${table_name} -> ${hdfs_dir}/${table_name}.csv"
}

split_fact_table_by_dt() {
  local table_name="$1"
  local local_file="${LOCAL_RAW_DIR}/${table_name}.csv"
  local table_tmp_dir="${TMP_DIR}/${table_name}"

  require_file "${local_file}"
  mkdir -p "${table_tmp_dir}"

  awk -F',' -v out_dir="${table_tmp_dir}" '
    NR == 1 {
      sub(/^\xef\xbb\xbf/, "", $1)
      header = $0
      dt_col = 0
      for (i = 1; i <= NF; i++) {
        gsub(/\r/, "", $i)
        if ($i == "dt") {
          dt_col = i
          break
        }
      }
      if (dt_col == 0) {
        print "No dt column found" > "/dev/stderr"
        exit 2
      }
      next
    }
    NR > 1 {
      dt = $dt_col
      gsub(/\r/, "", dt)
      file = out_dir "/" dt ".csv"
      if (!(dt in seen)) {
        gsub(/\r/, "", header)
        print header > file
        seen[dt] = 1
      }
      gsub(/\r/, "", $0)
      print $0 >> file
    }
  ' "${local_file}"
}

upload_fact_table() {
  local table_name="$1"
  local table_tmp_dir="${TMP_DIR}/${table_name}"
  local partition_files=()

  split_fact_table_by_dt "${table_name}"

  shopt -s nullglob
  partition_files=("${table_tmp_dir}"/*.csv)
  shopt -u nullglob
  if [[ ${#partition_files[@]} -eq 0 ]]; then
    echo "No fact rows found, skipped upload: ${table_name}"
    return
  fi

  for partition_file in "${partition_files[@]}"; do
    local dt
    dt="$(basename "${partition_file}" .csv)"
    local hdfs_dir="${HDFS_ROOT}/ods/${table_name}/dt=${dt}"
    hdfs dfs -mkdir -p "${hdfs_dir}"
    hdfs dfs -put -f "${partition_file}" "${hdfs_dir}/${table_name}.csv"
    echo "Uploaded fact table partition: ${table_name}, dt=${dt} -> ${hdfs_dir}/${table_name}.csv"
  done
}

echo "Project root: ${PROJECT_ROOT}"
echo "Local raw data directory: ${LOCAL_RAW_DIR}"
echo "HDFS root: ${HDFS_ROOT}"

upload_dimension_table "dim_area"
upload_dimension_table "uav_route"

upload_fact_table "traffic_flow"
upload_fact_table "delivery_order"
upload_fact_table "weather"
upload_fact_table "airspace_control"
upload_fact_table "uav_flight_record"

echo "Raw data upload completed."
hdfs dfs -ls -R "${HDFS_ROOT}/ods"
