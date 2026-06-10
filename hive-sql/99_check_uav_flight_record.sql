USE low_altitude_logistics;

SELECT 'ods_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM ods_uav_flight_record;
SELECT 'dwd_uav_flight_record' AS table_name, COUNT(*) AS row_count FROM dwd_uav_flight_record;

SELECT
    dt,
    flight_status,
    COUNT(*) AS flight_count,
    ROUND(AVG(actual_flight_time_min), 2) AS avg_actual_flight_time_min
FROM dwd_uav_flight_record
GROUP BY dt, flight_status
ORDER BY dt, flight_status;

SELECT
    dt,
    route_id,
    route_order_count,
    flight_count,
    successful_flight_count,
    failed_flight_count,
    metric_source,
    ROUND(avg_flight_time_min, 2) AS dynamic_avg_flight_time_min,
    ROUND(success_rate, 4) AS dynamic_success_rate
FROM dws_route_day_stats
WHERE flight_count > 0
ORDER BY dt, flight_count DESC
LIMIT 30;
