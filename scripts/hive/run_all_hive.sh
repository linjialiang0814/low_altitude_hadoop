#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SQL_ROOT="${PROJECT_ROOT}/hive-sql"
CHECK_MODE="${CHECK_MODE:-light}"

run_sql() {
  local sql_file="$1"
  echo "============================================================"
  echo "Running: ${sql_file}"
  echo "============================================================"
  hive --hiveconf hive.execution.engine=mr -f "${sql_file}"
}

run_sql "${SQL_ROOT}/00_create_database.sql"
run_sql "${SQL_ROOT}/ods/01_create_ods_tables.sql"
run_sql "${SQL_ROOT}/ods/02_repair_ods_partitions.sql"
run_sql "${SQL_ROOT}/dwd/01_create_dwd_tables.sql"
run_sql "${SQL_ROOT}/dwd/02_load_dwd_tables.sql"
run_sql "${SQL_ROOT}/dwd/03_quality_report.sql"
run_sql "${SQL_ROOT}/dwd/04_quality_summary.sql"
run_sql "${SQL_ROOT}/dws/01_create_dws_tables.sql"
run_sql "${SQL_ROOT}/dws/02_load_dws_tables.sql"
run_sql "${SQL_ROOT}/ads/01_create_ads_tables.sql"
run_sql "${SQL_ROOT}/ads/02_load_ads_tables.sql"
case "${CHECK_MODE}" in
  light)
    run_sql "${SQL_ROOT}/99_check_results_light.sql"
    ;;
  deep)
    run_sql "${SQL_ROOT}/99_check_results.sql"
    ;;
  none)
    echo "Skip Hive result check because CHECK_MODE=none."
    ;;
  *)
    echo "Unsupported CHECK_MODE: ${CHECK_MODE}" >&2
    echo "Supported modes: light, deep, none" >&2
    exit 1
    ;;
esac

echo "Hive warehouse pipeline completed."
