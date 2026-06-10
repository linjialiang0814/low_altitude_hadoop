#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

hive --hiveconf hive.execution.engine=mr -f "${PROJECT_ROOT}/hive-sql/99_check_uav_flight_record.sql"
