USE low_altitude_logistics;

SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT OVERWRITE TABLE dws_area_day_stats PARTITION (dt)
SELECT
    a.area_id,
    a.area_name,
    a.area_type,
    COALESCE(o.order_count, 0) AS order_count,
    COALESCE(o.uav_available_order_count, 0) AS uav_available_order_count,
    COALESCE(o.avg_ground_time_min, 0.0) AS avg_ground_time_min,
    COALESCE(o.avg_uav_time_min, 0.0) AS avg_uav_time_min,
    COALESCE(o.avg_saved_time_min, 0.0) AS avg_saved_time_min,
    COALESCE(t.avg_congestion_index, 0.0) AS avg_congestion_index,
    COALESCE(t.avg_speed, 0.0) AS avg_speed,
    COALESCE(w.avg_weather_risk_level, 1.0) AS avg_weather_risk_level,
    d.dt
FROM dwd_dim_area a
JOIN (
    SELECT dt FROM dwd_delivery_order
    UNION
    SELECT dt FROM dwd_traffic_flow
    UNION
    SELECT dt FROM dwd_weather
    UNION
    SELECT dt FROM dwd_airspace_control
    UNION
    SELECT dt FROM dwd_uav_flight_record
) d
LEFT JOIN (
    SELECT
        start_area_id AS area_id,
        dt,
        COUNT(order_id) AS order_count,
        SUM(CASE WHEN uav_available = 1 THEN 1 ELSE 0 END) AS uav_available_order_count,
        AVG(ground_estimated_time_min) AS avg_ground_time_min,
        AVG(CASE WHEN uav_available = 1 THEN uav_estimated_time_min ELSE NULL END) AS avg_uav_time_min,
        AVG(CASE WHEN uav_available = 1 THEN ground_estimated_time_min - uav_estimated_time_min ELSE NULL END) AS avg_saved_time_min
    FROM dwd_delivery_order
    WHERE order_status <> 'cancelled'
    GROUP BY start_area_id, dt
) o ON a.area_id = o.area_id AND d.dt = o.dt
LEFT JOIN (
    SELECT
        area_id,
        dt,
        AVG(congestion_index) AS avg_congestion_index,
        AVG(avg_speed) AS avg_speed
    FROM dwd_traffic_flow
    GROUP BY area_id, dt
) t ON a.area_id = t.area_id AND d.dt = t.dt
LEFT JOIN (
    SELECT
        area_id,
        dt,
        AVG(weather_risk_level) AS avg_weather_risk_level
    FROM dwd_weather
    GROUP BY area_id, dt
) w ON a.area_id = w.area_id AND d.dt = w.dt;

INSERT OVERWRITE TABLE dws_route_day_stats PARTITION (dt)
SELECT
    r.route_id,
    r.start_area_id,
    r.end_area_id,
    sa.area_name AS start_area_name,
    ea.area_name AS end_area_name,
    r.flight_distance_km,
    COALESCE(f.avg_actual_flight_time_min, r.avg_flight_time_min) AS avg_flight_time_min,
    COALESCE(f.actual_success_rate, r.success_rate) AS success_rate,
    r.risk_level,
    r.route_status,
    COALESCE(o.route_order_count, 0) AS route_order_count,
    COALESCE(f.flight_count, 0) AS flight_count,
    COALESCE(f.successful_flight_count, 0) AS successful_flight_count,
    COALESCE(f.failed_flight_count, 0) AS failed_flight_count,
    CASE WHEN f.flight_count IS NOT NULL THEN 'flight_record' ELSE 'route_static_fallback' END AS metric_source,
    d.dt
FROM dwd_uav_route r
LEFT JOIN dwd_dim_area sa ON r.start_area_id = sa.area_id
LEFT JOIN dwd_dim_area ea ON r.end_area_id = ea.area_id
JOIN (
    SELECT dt FROM dwd_delivery_order
    UNION
    SELECT dt FROM dwd_traffic_flow
    UNION
    SELECT dt FROM dwd_weather
    UNION
    SELECT dt FROM dwd_airspace_control
    UNION
    SELECT dt FROM dwd_uav_flight_record
) d
LEFT JOIN (
    SELECT
        route_id,
        dt,
        COUNT(order_id) AS route_order_count
    FROM dwd_delivery_order
    WHERE route_id IS NOT NULL
      AND route_id <> ''
      AND order_status <> 'cancelled'
    GROUP BY route_id, dt
) o ON r.route_id = o.route_id AND d.dt = o.dt
LEFT JOIN (
    SELECT
        route_id,
        dt,
        COUNT(flight_id) AS flight_count,
        SUM(CASE WHEN flight_status = 'success' THEN 1 ELSE 0 END) AS successful_flight_count,
        SUM(CASE WHEN flight_status = 'failed' THEN 1 ELSE 0 END) AS failed_flight_count,
        AVG(CASE WHEN flight_status = 'success' THEN actual_flight_time_min ELSE NULL END) AS avg_actual_flight_time_min,
        SUM(CASE WHEN flight_status = 'success' THEN 1.0 ELSE 0.0 END) / COUNT(flight_id) AS actual_success_rate
    FROM dwd_uav_flight_record
    WHERE flight_status IN ('success', 'failed')
    GROUP BY route_id, dt
) f ON r.route_id = f.route_id AND d.dt = f.dt;

INSERT OVERWRITE TABLE dws_airspace_control_day_stats PARTITION (dt)
SELECT
    a.area_id,
    a.area_name,
    a.area_type,
    COALESCE(c.control_count, 0) AS control_count,
    COALESCE(c.limited_count, 0) AS limited_count,
    COALESCE(c.forbidden_count, 0) AS forbidden_count,
    COALESCE(c.temporary_count, 0) AS temporary_count,
    COALESCE(c.avg_impact_level, 0.0) AS avg_impact_level,
    COALESCE(c.max_impact_level, 0) AS max_impact_level,
    LEAST(
        COALESCE(c.avg_impact_level, 0.0) / 5.0 * 70.0
        + COALESCE(c.forbidden_count, 0) * 10.0,
        100.0
    ) AS control_pressure_score,
    d.dt
FROM dwd_dim_area a
JOIN (
    SELECT dt FROM dwd_delivery_order
    UNION
    SELECT dt FROM dwd_traffic_flow
    UNION
    SELECT dt FROM dwd_weather
    UNION
    SELECT dt FROM dwd_airspace_control
) d
LEFT JOIN (
    SELECT
        area_id,
        dt,
        COUNT(control_id) AS control_count,
        SUM(CASE WHEN control_type = 'limited' THEN 1 ELSE 0 END) AS limited_count,
        SUM(CASE WHEN control_type = 'forbidden' THEN 1 ELSE 0 END) AS forbidden_count,
        SUM(CASE WHEN control_type = 'temporary' THEN 1 ELSE 0 END) AS temporary_count,
        AVG(impact_level) AS avg_impact_level,
        MAX(impact_level) AS max_impact_level
    FROM dwd_airspace_control
    GROUP BY area_id, dt
) c ON a.area_id = c.area_id AND d.dt = c.dt;

INSERT OVERWRITE TABLE dws_area_time_slot_stats PARTITION (dt)
SELECT
    a.area_id,
    a.area_name,
    a.area_type,
    d.time_slot,
    COALESCE(o.order_count, 0) AS order_count,
    COALESCE(o.uav_available_order_count, 0) AS uav_available_order_count,
    COALESCE(o.avg_ground_time_min, 0.0) AS avg_ground_time_min,
    COALESCE(o.avg_uav_time_min, 0.0) AS avg_uav_time_min,
    COALESCE(o.avg_saved_time_min, 0.0) AS avg_saved_time_min,
    COALESCE(t.avg_congestion_index, 0.0) AS avg_congestion_index,
    COALESCE(t.avg_speed, 0.0) AS avg_speed,
    COALESCE(w.avg_weather_risk_level, 1.0) AS avg_weather_risk_level,
    COALESCE(c.control_count, 0) AS control_count,
    COALESCE(c.forbidden_count, 0) AS forbidden_count,
    COALESCE(c.avg_impact_level, 0.0) AS avg_control_impact_level,
    LEAST(
        COALESCE(c.avg_impact_level, 0.0) / 5.0 * 70.0
        + COALESCE(c.forbidden_count, 0) * 10.0,
        100.0
    ) AS control_pressure_score,
    d.dt
FROM dwd_dim_area a
JOIN (
    SELECT dt, time_slot FROM dwd_delivery_order
    UNION
    SELECT dt, time_slot FROM dwd_traffic_flow
    UNION
    SELECT dt, time_slot FROM dwd_weather
    UNION
    SELECT dt, time_slot FROM dwd_airspace_control
) d
LEFT JOIN (
    SELECT
        start_area_id AS area_id,
        dt,
        time_slot,
        COUNT(order_id) AS order_count,
        SUM(CASE WHEN uav_available = 1 THEN 1 ELSE 0 END) AS uav_available_order_count,
        AVG(ground_estimated_time_min) AS avg_ground_time_min,
        AVG(CASE WHEN uav_available = 1 THEN uav_estimated_time_min ELSE NULL END) AS avg_uav_time_min,
        AVG(CASE WHEN uav_available = 1 THEN ground_estimated_time_min - uav_estimated_time_min ELSE NULL END) AS avg_saved_time_min
    FROM dwd_delivery_order
    WHERE order_status <> 'cancelled'
    GROUP BY start_area_id, dt, time_slot
) o ON a.area_id = o.area_id AND d.dt = o.dt AND d.time_slot = o.time_slot
LEFT JOIN (
    SELECT
        area_id,
        dt,
        time_slot,
        AVG(congestion_index) AS avg_congestion_index,
        AVG(avg_speed) AS avg_speed
    FROM dwd_traffic_flow
    GROUP BY area_id, dt, time_slot
) t ON a.area_id = t.area_id AND d.dt = t.dt AND d.time_slot = t.time_slot
LEFT JOIN (
    SELECT
        area_id,
        dt,
        time_slot,
        AVG(weather_risk_level) AS avg_weather_risk_level
    FROM dwd_weather
    GROUP BY area_id, dt, time_slot
) w ON a.area_id = w.area_id AND d.dt = w.dt AND d.time_slot = w.time_slot
LEFT JOIN (
    SELECT
        area_id,
        dt,
        time_slot,
        COUNT(control_id) AS control_count,
        SUM(CASE WHEN control_type = 'forbidden' THEN 1 ELSE 0 END) AS forbidden_count,
        AVG(impact_level) AS avg_impact_level
    FROM dwd_airspace_control
    GROUP BY area_id, dt, time_slot
) c ON a.area_id = c.area_id AND d.dt = c.dt AND d.time_slot = c.time_slot;

INSERT OVERWRITE TABLE dws_airspace_control_time_slot_stats PARTITION (dt)
SELECT
    a.area_id,
    a.area_name,
    a.area_type,
    d.time_slot,
    COALESCE(c.control_count, 0) AS control_count,
    COALESCE(c.limited_count, 0) AS limited_count,
    COALESCE(c.forbidden_count, 0) AS forbidden_count,
    COALESCE(c.temporary_count, 0) AS temporary_count,
    COALESCE(c.avg_impact_level, 0.0) AS avg_impact_level,
    COALESCE(c.max_impact_level, 0) AS max_impact_level,
    LEAST(
        COALESCE(c.avg_impact_level, 0.0) / 5.0 * 70.0
        + COALESCE(c.forbidden_count, 0) * 10.0,
        100.0
    ) AS control_pressure_score,
    d.dt
FROM dwd_dim_area a
JOIN (
    SELECT dt, time_slot FROM dwd_delivery_order
    UNION
    SELECT dt, time_slot FROM dwd_traffic_flow
    UNION
    SELECT dt, time_slot FROM dwd_weather
    UNION
    SELECT dt, time_slot FROM dwd_airspace_control
) d
LEFT JOIN (
    SELECT
        area_id,
        dt,
        time_slot,
        COUNT(control_id) AS control_count,
        SUM(CASE WHEN control_type = 'limited' THEN 1 ELSE 0 END) AS limited_count,
        SUM(CASE WHEN control_type = 'forbidden' THEN 1 ELSE 0 END) AS forbidden_count,
        SUM(CASE WHEN control_type = 'temporary' THEN 1 ELSE 0 END) AS temporary_count,
        AVG(impact_level) AS avg_impact_level,
        MAX(impact_level) AS max_impact_level
    FROM dwd_airspace_control
    GROUP BY area_id, dt, time_slot
) c ON a.area_id = c.area_id AND d.dt = c.dt AND d.time_slot = c.time_slot;
