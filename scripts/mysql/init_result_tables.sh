#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SQL_FILE="${PROJECT_ROOT}/scripts/mysql/init_result_tables.sql"

if [[ ! -f "${SQL_FILE}" ]]; then
  echo "SQL file not found: ${SQL_FILE}" >&2
  exit 1
fi

echo "Initializing MySQL result database and tables..."
echo "This script uses sudo mysql, so it may ask for your WSL user password."
sudo mysql < "${SQL_FILE}"
echo "MySQL result tables initialized."

