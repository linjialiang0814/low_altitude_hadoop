#!/usr/bin/env bash
set -euo pipefail

OUTPUT_PATH="${OUTPUT_PATH:-/data/low_altitude/mapreduce/area_order_count}"

hdfs dfs -ls "${OUTPUT_PATH}"
hdfs dfs -cat "${OUTPUT_PATH}/part-r-00000" | head -n 20

