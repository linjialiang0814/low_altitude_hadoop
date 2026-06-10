#!/usr/bin/env bash
set -euo pipefail

MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MYSQL_DATABASE="${MYSQL_DATABASE:-low_altitude_logistics}"

mysql -u"${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}" -e "
SELECT 'area_recommendation' AS table_name, COUNT(*) AS row_count FROM area_recommendation;
SELECT 'area_overall_recommendation' AS table_name, COUNT(*) AS row_count FROM area_overall_recommendation;
SELECT 'area_time_slot_recommendation' AS table_name, COUNT(*) AS row_count FROM area_time_slot_recommendation;
SELECT 'map_area_node' AS table_name, COUNT(*) AS row_count FROM map_area_node;
SELECT 'map_route_edge' AS table_name, COUNT(*) AS row_count FROM map_route_edge;
SELECT 'delivery_mode_compare' AS table_name, COUNT(*) AS row_count FROM delivery_mode_compare;
SELECT 'route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM route_efficiency_rank;
SELECT
  dt,
  route_id,
  flight_count,
  successful_flight_count,
  failed_flight_count,
  metric_source,
  ROUND(avg_flight_time_min, 2) AS avg_flight_time_min,
  ROUND(success_rate, 4) AS success_rate,
  ROUND(success_score, 2) AS success_score,
  ROUND(risk_safety_score, 2) AS risk_safety_score,
  ROUND(time_efficiency_score, 2) AS time_efficiency_score,
  ROUND(flight_activity_score, 2) AS flight_activity_score,
  ROUND(data_confidence_score, 2) AS data_confidence_score,
  ROUND(route_stability_score, 2) AS route_stability_score,
  ROUND(route_recommend_score, 2) AS route_recommend_score,
  route_recommend_level
FROM route_efficiency_rank
ORDER BY dt, route_recommend_score DESC
LIMIT 10;
SELECT
  dt,
  area_id,
  area_name,
  order_count,
  airspace_control_count,
  airspace_forbidden_count,
  ROUND(airspace_control_pressure_score, 2) AS airspace_control_pressure_score,
  ROUND(airspace_safety_score, 2) AS airspace_safety_score,
  ROUND(area_recommend_score, 2) AS area_recommend_score,
  recommend_level
FROM area_recommendation
ORDER BY dt, area_recommend_score DESC
LIMIT 10;
SELECT
  area_id,
  area_name,
  start_dt,
  end_dt,
  day_count,
  total_order_count,
  ROUND(avg_airspace_control_pressure_score, 2) AS avg_airspace_control_pressure_score,
  ROUND(avg_airspace_safety_score, 2) AS avg_airspace_safety_score,
  ROUND(overall_recommend_score, 2) AS overall_recommend_score,
  overall_recommend_level
FROM area_overall_recommendation
ORDER BY overall_recommend_score DESC
LIMIT 10;
SELECT
  dt,
  time_slot,
  area_id,
  area_name,
  order_count,
  ROUND(airspace_control_pressure_score, 2) AS airspace_control_pressure_score,
  ROUND(airspace_safety_score, 2) AS airspace_safety_score,
  ROUND(time_slot_recommend_score, 2) AS time_slot_recommend_score,
  time_slot_recommend_level
FROM area_time_slot_recommendation
ORDER BY time_slot_recommend_score DESC, dt DESC
LIMIT 10;
"
