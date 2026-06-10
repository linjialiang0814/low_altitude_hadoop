#!/usr/bin/env bash
set -euo pipefail

DATABASE="${DATABASE:-low_altitude_logistics}"

TABLES=(
  dwd_dim_area
  dwd_uav_route
  dwd_traffic_flow
  dwd_delivery_order
  dwd_weather
  dwd_airspace_control
  dwd_uav_flight_record
  dwd_data_quality_report
  dwd_data_quality_summary
  dws_area_day_stats
  dws_route_day_stats
  dws_airspace_control_day_stats
  dws_area_time_slot_stats
  dws_airspace_control_time_slot_stats
  ads_area_recommendation
  ads_delivery_mode_compare
  ads_route_efficiency_rank
  spark_ads_area_recommendation
  spark_ads_area_time_slot_recommendation
  spark_ads_delivery_mode_compare
  spark_ads_route_efficiency_rank
  spark_ads_area_overall_recommendation
)

for table_name in "${TABLES[@]}"; do
  echo "============================================================"
  echo "${table_name}"
  echo "============================================================"
  if ! hive --hiveconf hive.execution.engine=mr -e "USE ${DATABASE}; DESCRIBE FORMATTED ${table_name};" \
    | grep -E "InputFormat:|OutputFormat:|Serde Library:"; then
    echo "WARN: ${table_name} is not available or storage format cannot be inspected yet."
  fi
done
