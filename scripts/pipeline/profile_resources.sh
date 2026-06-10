#!/usr/bin/env bash
set -uo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/performance}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
REPORT_FILE="${LOG_DIR}/performance_profile_${RUN_ID}.md"

HDFS_ROOT="${HDFS_ROOT:-/data/low_altitude}"
DATABASE="${DATABASE:-low_altitude_logistics}"
MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"
PROFILE_DEEP_COUNTS="${PROFILE_DEEP_COUNTS:-false}"

mkdir -p "${LOG_DIR}"

section() {
  local title="$1"
  {
    echo
    echo "## ${title}"
    echo
  } >> "${REPORT_FILE}"
}

run_block() {
  local title="$1"
  shift

  section "${title}"
  {
    echo '```text'
    echo "$ $*"
  } >> "${REPORT_FILE}"

  if "$@" >> "${REPORT_FILE}" 2>&1; then
    true
  else
    echo "[profile] command failed or unavailable: $*" >> "${REPORT_FILE}"
  fi

  echo '```' >> "${REPORT_FILE}"
}

run_hive_sql() {
  local title="$1"
  local sql="$2"

  section "${title}"
  {
    echo '```text'
    echo "$ hive -e \"${sql}\""
  } >> "${REPORT_FILE}"

  if command -v hive >/dev/null 2>&1; then
    hive --hiveconf hive.execution.engine=mr -e "${sql}" >> "${REPORT_FILE}" 2>&1
  else
    echo "[profile] hive command not found" >> "${REPORT_FILE}"
  fi

  echo '```' >> "${REPORT_FILE}"
}

run_mysql_sql() {
  local title="$1"
  local sql="$2"

  section "${title}"
  {
    echo '```text'
    echo "$ mysql -e \"${sql}\""
  } >> "${REPORT_FILE}"

  if command -v mysql >/dev/null 2>&1; then
    mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}" -e "${sql}" >> "${REPORT_FILE}" 2>&1
  else
    echo "[profile] mysql command not found" >> "${REPORT_FILE}"
  fi

  echo '```' >> "${REPORT_FILE}"
}

cat > "${REPORT_FILE}" <<REPORT
# Step11.2 Performance Resource Profile

- Run ID: ${RUN_ID}
- Project root: ${PROJECT_ROOT}
- HDFS root: ${HDFS_ROOT}
- Hive database: ${DATABASE}
- MySQL database: ${MYSQL_DATABASE}
- Deep Hive counts: ${PROFILE_DEEP_COUNTS}
- Generated at: $(date '+%F %T')

REPORT

run_block "System Memory" free -h
run_block "Disk Usage" df -h
run_block "Project Local Size" du -sh "${PROJECT_ROOT}"
run_block "Pipeline Logs Size" du -sh "${PROJECT_ROOT}/logs"

if command -v hdfs >/dev/null 2>&1; then
  run_block "HDFS Root Count" hdfs dfs -count -q "${HDFS_ROOT}"
  run_block "HDFS Root Size" hdfs dfs -du -h -s "${HDFS_ROOT}"
  run_block "HDFS Layer Size" hdfs dfs -du -h "${HDFS_ROOT}"
else
  section "HDFS"
  echo "hdfs command not found." >> "${REPORT_FILE}"
fi

run_hive_sql "Hive Lightweight Metadata" "
USE ${DATABASE};
DESCRIBE FORMATTED dwd_delivery_order;
DESCRIBE FORMATTED dws_area_day_stats;
DESCRIBE FORMATTED spark_ads_area_recommendation;
SHOW PARTITIONS dwd_delivery_order;
SHOW PARTITIONS dwd_traffic_flow;
SHOW PARTITIONS dwd_weather;
SHOW PARTITIONS dwd_airspace_control;
SHOW PARTITIONS dwd_uav_flight_record;
SHOW PARTITIONS dws_area_day_stats;
SHOW PARTITIONS dws_area_time_slot_stats;
"

if [[ "${PROFILE_DEEP_COUNTS}" == "true" || "${PROFILE_DEEP_COUNTS}" == "1" ]]; then
  run_hive_sql "Hive Deep Row Counts" "
USE ${DATABASE};
SELECT 'dwd_delivery_order' AS table_name, COUNT(*) AS row_count FROM dwd_delivery_order
UNION ALL SELECT 'dwd_traffic_flow', COUNT(*) FROM dwd_traffic_flow
UNION ALL SELECT 'dwd_weather', COUNT(*) FROM dwd_weather
UNION ALL SELECT 'dwd_airspace_control', COUNT(*) FROM dwd_airspace_control
UNION ALL SELECT 'dwd_uav_flight_record', COUNT(*) FROM dwd_uav_flight_record
UNION ALL SELECT 'dws_area_day_stats', COUNT(*) FROM dws_area_day_stats
UNION ALL SELECT 'dws_route_day_stats', COUNT(*) FROM dws_route_day_stats
UNION ALL SELECT 'dws_area_time_slot_stats', COUNT(*) FROM dws_area_time_slot_stats
UNION ALL SELECT 'spark_ads_area_recommendation', COUNT(*) FROM spark_ads_area_recommendation
UNION ALL SELECT 'spark_ads_route_efficiency_rank', COUNT(*) FROM spark_ads_route_efficiency_rank;
  "

  run_hive_sql "Hive Deep Partition Counts" "
USE ${DATABASE};
SELECT 'dwd_delivery_order' AS table_name, COUNT(DISTINCT dt) AS partition_count FROM dwd_delivery_order
UNION ALL SELECT 'dwd_traffic_flow', COUNT(DISTINCT dt) FROM dwd_traffic_flow
UNION ALL SELECT 'dwd_weather', COUNT(DISTINCT dt) FROM dwd_weather
UNION ALL SELECT 'dwd_airspace_control', COUNT(DISTINCT dt) FROM dwd_airspace_control
UNION ALL SELECT 'dwd_uav_flight_record', COUNT(DISTINCT dt) FROM dwd_uav_flight_record
UNION ALL SELECT 'dws_area_day_stats', COUNT(DISTINCT dt) FROM dws_area_day_stats
UNION ALL SELECT 'dws_area_time_slot_stats', COUNT(DISTINCT dt) FROM dws_area_time_slot_stats;
  "
else
  section "Hive Deep Counts"
  cat >> "${REPORT_FILE}" <<'REPORT'
Deep Hive row counts were skipped to avoid launching many MapReduce jobs during routine profiling.

Run with `PROFILE_DEEP_COUNTS=true` when exact Hive row counts are needed:

```bash
PROFILE_DEEP_COUNTS=true ./scripts/pipeline/profile_resources.sh
```
REPORT
fi

run_mysql_sql "MySQL Result Row Counts" "
SELECT 'area_recommendation' AS table_name, COUNT(*) AS row_count FROM area_recommendation
UNION ALL SELECT 'area_overall_recommendation', COUNT(*) FROM area_overall_recommendation
UNION ALL SELECT 'area_time_slot_recommendation', COUNT(*) FROM area_time_slot_recommendation
UNION ALL SELECT 'route_efficiency_rank', COUNT(*) FROM route_efficiency_rank
UNION ALL SELECT 'map_area_node', COUNT(*) FROM map_area_node
UNION ALL SELECT 'map_route_edge', COUNT(*) FROM map_route_edge;
"

if command -v yarn >/dev/null 2>&1; then
  run_block "YARN Applications" yarn application -list
else
  section "YARN"
  echo "yarn command not found." >> "${REPORT_FILE}"
fi

section "Recommended Interpretation"
cat >> "${REPORT_FILE}" <<'REPORT'
- If row counts are small, keep Spark resources conservative: `SPARK_NUM_EXECUTORS=1`, `SPARK_EXECUTOR_MEMORY=1g`, `SPARK_SQL_SHUFFLE_PARTITIONS=4..8`.
- If HDFS file counts grow quickly, prioritize partition pruning, file compaction, and avoiding tiny files.
- If Spark stages spend most time in shuffle, reduce unnecessary joins or tune `SPARK_SQL_SHUFFLE_PARTITIONS`.
- If MySQL sync is slow, check ADS row counts first, then consider batch size and indexes.
- Routine profiling should avoid full Hive `COUNT(*)` scans; use `PROFILE_DEEP_COUNTS=true` only for deep verification.
REPORT

echo "[profile] performance profile written to: ${REPORT_FILE}"
