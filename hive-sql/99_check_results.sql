USE low_altitude_logistics;

SELECT 'ods_dim_area' AS table_name, COUNT(*) AS row_count FROM ods_dim_area;
SELECT 'ods_uav_route' AS table_name, COUNT(*) AS row_count FROM ods_uav_route;
SELECT 'ods_traffic_flow' AS table_name, COUNT(*) AS row_count FROM ods_traffic_flow;
SELECT 'ods_delivery_order' AS table_name, COUNT(*) AS row_count FROM ods_delivery_order;
SELECT 'ods_weather' AS table_name, COUNT(*) AS row_count FROM ods_weather;
SELECT 'ods_airspace_control' AS table_name, COUNT(*) AS row_count FROM ods_airspace_control;
SELECT 'ods_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM ods_uav_flight_record;

SELECT 'dwd_dim_area' AS table_name, COUNT(*) AS row_count FROM dwd_dim_area;
SELECT 'dwd_uav_route' AS table_name, COUNT(*) AS row_count FROM dwd_uav_route;
SELECT 'dwd_traffic_flow' AS table_name, COUNT(*) AS row_count FROM dwd_traffic_flow;
SELECT 'dwd_delivery_order' AS table_name, COUNT(*) AS row_count FROM dwd_delivery_order;
SELECT 'dwd_weather' AS table_name, COUNT(*) AS row_count FROM dwd_weather;
SELECT 'dwd_airspace_control' AS table_name, COUNT(*) AS row_count FROM dwd_airspace_control;
SELECT 'dwd_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM dwd_uav_flight_record;
SELECT 'dwd_data_quality_report' AS table_name, COUNT(*) AS row_count FROM dwd_data_quality_report;
SELECT 'dwd_data_quality_summary' AS table_name, COUNT(*) AS row_count FROM dwd_data_quality_summary;

SELECT 'dws_area_day_stats' AS table_name, COUNT(*) AS row_count FROM dws_area_day_stats;
SELECT 'dws_route_day_stats' AS table_name, COUNT(*) AS row_count FROM dws_route_day_stats;
SELECT 'dws_airspace_control_day_stats' AS table_name, COUNT(*) AS row_count FROM dws_airspace_control_day_stats;
SELECT 'dws_area_time_slot_stats' AS table_name, COUNT(*) AS row_count FROM dws_area_time_slot_stats;
SELECT 'dws_airspace_control_time_slot_stats' AS table_name, COUNT(*) AS row_count FROM dws_airspace_control_time_slot_stats;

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
WHERE flight_count > 0
ORDER BY dt, flight_count DESC
LIMIT 20;

SELECT 'ads_area_recommendation' AS table_name, COUNT(*) AS row_count FROM ads_area_recommendation;
SELECT 'ads_delivery_mode_compare' AS table_name, COUNT(*) AS row_count FROM ads_delivery_mode_compare;
SELECT 'ads_route_efficiency_rank' AS table_name, COUNT(*) AS row_count FROM ads_route_efficiency_rank;

SELECT
    dt,
    COUNT(*) AS area_count,
    SUM(control_count) AS total_control_count,
    SUM(forbidden_count) AS total_forbidden_count,
    ROUND(MAX(control_pressure_score), 2) AS max_control_pressure_score
FROM dws_airspace_control_day_stats
GROUP BY dt
ORDER BY dt;

SELECT
    dt,
    time_slot,
    COUNT(*) AS area_count,
    SUM(order_count) AS total_order_count,
    ROUND(AVG(avg_congestion_index), 2) AS avg_congestion_index,
    SUM(control_count) AS total_control_count,
    ROUND(MAX(control_pressure_score), 2) AS max_control_pressure_score
FROM dws_area_time_slot_stats
GROUP BY dt, time_slot
ORDER BY dt, time_slot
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
WHERE quality_status <> 'passed'
ORDER BY
    CASE quality_status WHEN 'blocked' THEN 1 WHEN 'warning' THEN 2 ELSE 3 END,
    max_abnormal_rate DESC
LIMIT 20;

SELECT
    table_name,
    dt,
    rule_code,
    abnormal_count,
    abnormal_rate,
    severity
FROM dwd_data_quality_report
WHERE abnormal_count > 0
ORDER BY abnormal_rate DESC, abnormal_count DESC
LIMIT 20;
