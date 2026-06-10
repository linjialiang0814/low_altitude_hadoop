USE low_altitude_logistics;

SELECT 'dws_area_time_slot_stats' AS table_name, COUNT(*) AS row_count
FROM dws_area_time_slot_stats;

SELECT 'dws_airspace_control_time_slot_stats' AS table_name, COUNT(*) AS row_count
FROM dws_airspace_control_time_slot_stats;

SELECT
    dt,
    time_slot,
    COUNT(*) AS area_count,
    SUM(order_count) AS total_order_count,
    SUM(uav_available_order_count) AS total_uav_available_order_count,
    ROUND(AVG(avg_congestion_index), 4) AS avg_congestion_index,
    ROUND(AVG(avg_weather_risk_level), 4) AS avg_weather_risk_level,
    SUM(control_count) AS total_control_count,
    SUM(forbidden_count) AS total_forbidden_count,
    ROUND(MAX(control_pressure_score), 4) AS max_control_pressure_score
FROM dws_area_time_slot_stats
GROUP BY dt, time_slot
ORDER BY dt, time_slot;

SELECT
    dt,
    time_slot,
    area_id,
    area_name,
    order_count,
    uav_available_order_count,
    ROUND(avg_congestion_index, 4) AS avg_congestion_index,
    ROUND(avg_saved_time_min, 4) AS avg_saved_time_min,
    control_count,
    forbidden_count,
    ROUND(control_pressure_score, 4) AS control_pressure_score
FROM dws_area_time_slot_stats
WHERE time_slot IN ('morning_peak', 'evening_peak')
ORDER BY dt, time_slot, avg_congestion_index DESC, control_pressure_score DESC
LIMIT 40;

SELECT
    dt,
    time_slot,
    area_id,
    area_name,
    control_count,
    limited_count,
    forbidden_count,
    temporary_count,
    ROUND(avg_impact_level, 4) AS avg_impact_level,
    max_impact_level,
    ROUND(control_pressure_score, 4) AS control_pressure_score
FROM dws_airspace_control_time_slot_stats
WHERE control_count > 0
ORDER BY dt, time_slot, control_pressure_score DESC, control_count DESC
LIMIT 40;
