#!/usr/bin/env bash
set -euo pipefail

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"

echo "Listing ODS data under ${HDFS_ROOT}/ods"
hdfs dfs -ls -R "${HDFS_ROOT}/ods"

