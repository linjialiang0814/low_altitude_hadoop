#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${HIVE_HOME:-}" ]]; then
  echo "HIVE_HOME is not set." >&2
  exit 1
fi

if [[ -z "${SPARK_HOME:-}" ]]; then
  echo "SPARK_HOME is not set." >&2
  exit 1
fi

if [[ ! -f "${HIVE_HOME}/conf/hive-site.xml" ]]; then
  echo "hive-site.xml not found: ${HIVE_HOME}/conf/hive-site.xml" >&2
  exit 1
fi

mkdir -p "${SPARK_HOME}/conf"
cp "${HIVE_HOME}/conf/hive-site.xml" "${SPARK_HOME}/conf/hive-site.xml"

echo "Copied Hive config to Spark:"
echo "${SPARK_HOME}/conf/hive-site.xml"

