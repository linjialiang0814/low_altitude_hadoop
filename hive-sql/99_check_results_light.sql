USE low_altitude_logistics;

SHOW TABLES;

SHOW PARTITIONS ods_traffic_flow;
SHOW PARTITIONS ods_delivery_order;
SHOW PARTITIONS ods_weather;
SHOW PARTITIONS ods_airspace_control;
SHOW PARTITIONS ods_uav_flight_record;

SHOW PARTITIONS dwd_traffic_flow;
SHOW PARTITIONS dwd_delivery_order;
SHOW PARTITIONS dwd_weather;
SHOW PARTITIONS dwd_airspace_control;
SHOW PARTITIONS dwd_uav_flight_record;

SHOW PARTITIONS dws_area_day_stats;
SHOW PARTITIONS dws_route_day_stats;
SHOW PARTITIONS dws_airspace_control_day_stats;
SHOW PARTITIONS dws_area_time_slot_stats;
SHOW PARTITIONS dws_airspace_control_time_slot_stats;

SHOW PARTITIONS ads_area_recommendation;
SHOW PARTITIONS ads_delivery_mode_compare;
SHOW PARTITIONS ads_route_efficiency_rank;

SHOW PARTITIONS spark_ads_area_recommendation;
SHOW PARTITIONS spark_ads_area_time_slot_recommendation;
SHOW PARTITIONS spark_ads_delivery_mode_compare;
SHOW PARTITIONS spark_ads_route_efficiency_rank;

DESCRIBE FORMATTED dwd_delivery_order;
DESCRIBE FORMATTED dws_area_day_stats;
DESCRIBE FORMATTED spark_ads_area_recommendation;

SELECT
    dt,
    route_id,
    flight_count,
    successful_flight_count,
    failed_flight_count,
    metric_source,
    ROUND(avg_flight_time_min, 2) AS avg_flight_time_min,
    ROUND(success_rate, 4) AS success_rate
FROM dws_route_day_stats
ORDER BY dt, flight_count DESC
LIMIT 10;

SELECT
    dt,
    time_slot,
    area_id,
    area_name,
    order_count,
    ROUND(avg_congestion_index, 2) AS avg_congestion_index,
    control_count,
    ROUND(control_pressure_score, 2) AS control_pressure_score
FROM dws_area_time_slot_stats
ORDER BY dt, time_slot, area_id
LIMIT 20;

SELECT
    dt,
    area_id,
    area_name,
    order_count,
    ROUND(area_recommend_score, 2) AS area_recommend_score,
    recommend_level
FROM ads_area_recommendation
ORDER BY dt, area_recommend_score DESC
LIMIT 10;

SELECT
    table_name,
    dt,
    quality_status,
    abnormal_rule_count,
    high_abnormal_rule_count,
    total_abnormal_count,
    max_abnormal_rate
FROM dwd_data_quality_summary
ORDER BY
    CASE quality_status WHEN 'blocked' THEN 1 WHEN 'warning' THEN 2 ELSE 3 END,
    table_name,
    dt
LIMIT 20;
