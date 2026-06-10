#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <sql-file>" >&2
  exit 1
fi

SQL_FILE="$1"

if [[ ! -f "${SQL_FILE}" ]]; then
  echo "SQL file not found: ${SQL_FILE}" >&2
  exit 1
fi

echo "Running Hive SQL: ${SQL_FILE}"
hive --hiveconf hive.execution.engine=mr -f "${SQL_FILE}"
