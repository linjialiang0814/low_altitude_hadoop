#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
DATABASE="${DATABASE:-low_altitude_logistics}"
CHECK_STORAGE="${CHECK_STORAGE:-false}"

export DATABASE
if [[ -n "${DT:-}" ]]; then
  export DT
fi

echo "[dwd-quality-skill] project root: ${PROJECT_ROOT}"
echo "[dwd-quality-skill] database: ${DATABASE}"
if [[ -n "${DT:-}" ]]; then
  echo "[dwd-quality-skill] dt: ${DT}"
fi

bash "${PROJECT_ROOT}/scripts/hive/check_data_quality.sh"
bash "${PROJECT_ROOT}/scripts/hive/check_airspace_control.sh"
bash "${PROJECT_ROOT}/scripts/hive/check_uav_flight_record.sh"
bash "${PROJECT_ROOT}/scripts/hive/check_dws_time_slot.sh"

if [[ "${CHECK_STORAGE}" == "true" || "${CHECK_STORAGE}" == "1" ]]; then
  bash "${PROJECT_ROOT}/scripts/hive/check_storage_format.sh"
fi

echo "[dwd-quality-skill] completed."
