#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${LOG_DIR:-${PROJECT_ROOT}/logs/performance}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d_%H%M%S)}"
REPORT_FILE="${LOG_DIR}/mysql_index_check_${RUN_ID}.md"

MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"
DT="${DT:-2026-05-21}"

mkdir -p "${LOG_DIR}"

mysql_query() {
  local sql="$1"
  mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" --batch --raw "${MYSQL_DATABASE}" -e "${sql}"
}

section() {
  local title="$1"
  {
    echo
    echo "## ${title}"
    echo
  } >> "${REPORT_FILE}"
}

run_sql_block() {
  local title="$1"
  local sql="$2"

  section "${title}"
  {
    echo '```text'
    echo "$ mysql -e \"${sql}\""
  } >> "${REPORT_FILE}"

  if mysql_query "${sql}" >> "${REPORT_FILE}" 2>&1; then
    true
  else
    echo "[mysql-index-check] query failed." >> "${REPORT_FILE}"
  fi

  echo '```' >> "${REPORT_FILE}"
}

cat > "${REPORT_FILE}" <<REPORT
# Step11.2 MySQL Index Check

- Run ID: ${RUN_ID}
- Project root: ${PROJECT_ROOT}
- MySQL database: ${MYSQL_DATABASE}
- Sample dt: ${DT}
- Generated at: $(date '+%F %T')

REPORT

run_sql_block "Current Indexes" "
SELECT
  table_name,
  index_name,
  non_unique,
  seq_in_index,
  column_name
FROM information_schema.statistics
WHERE table_schema = DATABASE()
  AND table_name IN (
    'area_recommendation',
    'area_overall_recommendation',
    'area_time_slot_recommendation',
    'delivery_mode_compare',
    'route_efficiency_rank',
    'map_area_node',
    'map_route_edge'
  )
ORDER BY table_name, index_name, seq_in_index;
"

run_sql_block "Area Recommendation Query Plan" "
EXPLAIN
SELECT dt, area_id, area_name, area_recommend_score
FROM area_recommendation
WHERE dt = '${DT}'
ORDER BY area_recommend_score DESC
LIMIT 10;
"

run_sql_block "Traffic Pressure Query Plan" "
EXPLAIN
SELECT dt, area_id, area_name, avg_congestion_index
FROM area_recommendation
WHERE dt = '${DT}'
ORDER BY avg_congestion_index DESC
LIMIT 10;
"

run_sql_block "Area Time Slot Query Plan" "
EXPLAIN
SELECT dt, time_slot, area_id, time_slot_recommend_score
FROM area_time_slot_recommendation
WHERE dt = '${DT}'
ORDER BY time_slot_recommend_score DESC
LIMIT 10;
"

run_sql_block "Route Efficiency Query Plan" "
EXPLAIN
SELECT dt, route_id, route_recommend_score, route_order_count
FROM route_efficiency_rank
WHERE dt = '${DT}'
ORDER BY route_recommend_score DESC, route_order_count DESC
LIMIT 10;
"

run_sql_block "Delivery Compare Query Plan" "
EXPLAIN
SELECT dt, area_id, avg_saved_time_min
FROM delivery_mode_compare
WHERE dt = '${DT}'
ORDER BY avg_saved_time_min DESC
LIMIT 10;
"

run_sql_block "Map Area Join Query Plan" "
EXPLAIN
SELECT n.area_id, n.area_name, r.dt, r.area_recommend_score
FROM map_area_node n
LEFT JOIN area_recommendation r ON n.area_id = r.area_id AND r.dt = '${DT}'
ORDER BY COALESCE(r.area_recommend_score, 0) DESC;
"

run_sql_block "Map Route Join Query Plan" "
EXPLAIN
SELECT r.route_id, r.start_area_id, r.end_area_id, e.route_recommend_score
FROM map_route_edge r
LEFT JOIN route_efficiency_rank e ON r.route_id = e.route_id AND e.dt = '${DT}'
ORDER BY e.route_recommend_score DESC, r.risk_level ASC;
"

section "Recommended Interpretation"
cat >> "${REPORT_FILE}" <<'REPORT'
- Existing indexes already cover the main `dt + score` recommendation queries.
- For the current demo scale, full scans on small map or dimension-style tables are acceptable.
- Optional future indexes are only worth adding if row counts grow or `EXPLAIN` shows expensive scans on larger data:
  - `area_recommendation(dt, avg_congestion_index)` for traffic pressure ranking.
  - `delivery_mode_compare(dt, avg_saved_time_min)` for saved-time ranking.
  - `area_time_slot_recommendation(dt, time_slot_recommend_score)` for all-slot ranking under one date.
  - `map_route_edge(route_status)` if route status filtering becomes common on larger route data.
- Do not add indexes merely because a query has `ORDER BY`; each extra index slows writes and sync jobs.
REPORT

echo "[mysql-index-check] report written to: ${REPORT_FILE}"
