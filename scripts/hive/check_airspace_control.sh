#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SQL_FILE="${PROJECT_ROOT}/hive-sql/99_check_airspace_control.sql"

hive --hiveconf hive.execution.engine=mr -f "${SQL_FILE}"
