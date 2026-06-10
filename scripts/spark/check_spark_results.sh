#!/usr/bin/env bash
set -euo pipefail

DATABASE="${DATABASE:-low_altitude_logistics}"
DT="${DT:-}"

WHERE_CLAUSE=""
ORDER_CLAUSE="ORDER BY area_recommend_score DESC, dt DESC"
if [[ -n "${DT}" ]]; then
  WHERE_CLAUSE="WHERE dt = '${DT}'"
  ORDER_CLAUSE="ORDER BY area_recommend_score DESC"
  echo "Checking Spark ADS results for dt=${DT}"
else
  echo "Checking Spark ADS overall top results for all dates"
fi

hive --hiveconf hive.execution.engine=mr -e "
USE ${DATABASE};
SHOW TABLES LIKE 'spark_ads_*';
SELECT 'spark_ads_area_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_recommendation ${WHERE_CLAUSE};
SELECT 'spark_ads_area_time_slot_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_time_slot_recommendation ${WHERE_CLAUSE};
SELECT 'spark_ads_delivery_mode_compare' AS table_name, COUNT(*) AS row_count FROM spark_ads_delivery_mode_compare ${WHERE_CLAUSE};
SELECT 'spark_ads_route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM spark_ads_route_efficiency_rank ${WHERE_CLAUSE};
SELECT 'spark_ads_area_overall_recommendation' AS table_name, COUNT(*) AS row_count FROM spark_ads_area_overall_recommendation;
SELECT
  dt,
  area_id,
  area_name,
  order_count,
  airspace_control_count,
  airspace_forbidden_count,
  airspace_control_pressure_score,
  airspace_safety_score,
  area_recommend_score,
  recommend_level
FROM spark_ads_area_recommendation
${WHERE_CLAUSE}
${ORDER_CLAUSE}
LIMIT 10;

SELECT
  dt,
  time_slot,
  area_id,
  area_name,
  order_count,
  airspace_control_count,
  airspace_forbidden_count,
  airspace_control_pressure_score,
  airspace_safety_score,
  time_slot_recommend_score,
  time_slot_recommend_level
FROM spark_ads_area_time_slot_recommendation
${WHERE_CLAUSE}
ORDER BY time_slot_recommend_score DESC, dt DESC
LIMIT 10;

SELECT
  area_id,
  area_name,
  area_type,
  start_dt,
  end_dt,
  day_count,
  total_order_count,
  total_uav_available_order_count,
  overall_uav_available_ratio,
  avg_airspace_control_pressure_score,
  avg_airspace_safety_score,
  overall_recommend_score,
  overall_recommend_level
FROM spark_ads_area_overall_recommendation
ORDER BY overall_recommend_score DESC
LIMIT 10;

SELECT
  dt,
  route_id,
  route_order_count,
  flight_count,
  successful_flight_count,
  failed_flight_count,
  metric_source,
  avg_flight_time_min,
  success_rate,
  success_score,
  risk_safety_score,
  time_efficiency_score,
  flight_activity_score,
  data_confidence_score,
  route_stability_score,
  route_recommend_score,
  route_recommend_level
FROM spark_ads_route_efficiency_rank
${WHERE_CLAUSE}
ORDER BY route_recommend_score DESC, flight_count DESC
LIMIT 10;
"
