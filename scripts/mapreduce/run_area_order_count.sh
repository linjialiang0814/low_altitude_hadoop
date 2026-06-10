#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
JAR_FILE="${PROJECT_ROOT}/hadoop-mapreduce/target/hadoop-mapreduce-1.0.0.jar"
INPUT_PATH="${INPUT_PATH:-/data/low_altitude/ods/delivery_order}"
OUTPUT_PATH="${OUTPUT_PATH:-/data/low_altitude/mapreduce/area_order_count}"

if [[ ! -f "${JAR_FILE}" ]]; then
  echo "Jar not found: ${JAR_FILE}" >&2
  echo "Run ./scripts/mapreduce/build_mapreduce.sh first." >&2
  exit 1
fi

echo "Input path: ${INPUT_PATH}"
echo "Output path: ${OUTPUT_PATH}"

hdfs dfs -mkdir -p "$(dirname "${OUTPUT_PATH}")"
hdfs dfs -rm -r -f "${OUTPUT_PATH}"

hadoop jar "${JAR_FILE}" \
  "${INPUT_PATH}" \
  "${OUTPUT_PATH}"

echo "MapReduce job completed. Output:"
hdfs dfs -cat "${OUTPUT_PATH}/part-r-00000" | head
