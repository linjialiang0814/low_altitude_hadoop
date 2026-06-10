#!/usr/bin/env bash
set -euo pipefail

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"

echo "Initializing HDFS directories under ${HDFS_ROOT}"

hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/dim_area"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/uav_route"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/traffic_flow"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/delivery_order"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/weather"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/airspace_control"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ods/uav_flight_record"

hdfs dfs -mkdir -p "${HDFS_ROOT}/dwd"
hdfs dfs -mkdir -p "${HDFS_ROOT}/dws"
hdfs dfs -mkdir -p "${HDFS_ROOT}/ads"

echo "HDFS directory initialization completed."
hdfs dfs -ls "${HDFS_ROOT}"
