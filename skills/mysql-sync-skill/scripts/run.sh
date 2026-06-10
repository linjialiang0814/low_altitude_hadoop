#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INIT_MYSQL="${INIT_MYSQL:-false}"
CHECK_MYSQL="${CHECK_MYSQL:-true}"

echo "[mysql-sync-skill] project root: ${PROJECT_ROOT}"
echo "[mysql-sync-skill] init mysql: ${INIT_MYSQL}"
echo "[mysql-sync-skill] check mysql: ${CHECK_MYSQL}"

if [[ "${INIT_MYSQL}" == "true" || "${INIT_MYSQL}" == "1" ]]; then
  bash "${PROJECT_ROOT}/scripts/mysql/init_result_tables.sh"
fi

bash "${PROJECT_ROOT}/scripts/spark/sync_ads_to_mysql.sh"

if [[ "${CHECK_MYSQL}" == "true" || "${CHECK_MYSQL}" == "1" ]]; then
  bash "${PROJECT_ROOT}/scripts/mysql/check_result_tables.sh"
fi

echo "[mysql-sync-skill] completed."
