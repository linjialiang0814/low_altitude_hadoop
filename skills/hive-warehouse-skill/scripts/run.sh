#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

if [[ -n "${DATABASE:-}" ]]; then
  export DATABASE
fi

echo "[hive-warehouse-skill] project root: ${PROJECT_ROOT}"
if [[ -n "${DATABASE:-}" ]]; then
  echo "[hive-warehouse-skill] database: ${DATABASE}"
fi

bash "${PROJECT_ROOT}/scripts/hive/run_all_hive.sh"

echo "[hive-warehouse-skill] completed."
