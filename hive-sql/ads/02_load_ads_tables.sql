USE low_altitude_logistics;

SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT OVERWRITE TABLE ads_area_recommendation PARTITION (dt)
SELECT
    s.area_id,
    s.area_name,
    s.area_type,
    s.order_count,
    s.uav_available_order_count,
    s.uav_available_ratio,
    s.avg_congestion_index,
    s.avg_saved_time_min,
    s.traffic_pressure_score,
    s.uav_efficiency_score,
    s.weather_safety_score,
    s.route_stability_score,
    s.area_recommend_score,
    CASE
        WHEN s.area_recommend_score >= 80 THEN 'A'
        WHEN s.area_recommend_score >= 60 THEN 'B'
        WHEN s.area_recommend_score >= 40 THEN 'C'
        ELSE 'D'
    END AS recommend_level,
    s.dt
FROM (
    SELECT
        a.area_id,
        a.area_name,
        a.area_type,
        a.order_count,
        a.uav_available_order_count,
        CASE WHEN a.order_count = 0 THEN 0.0 ELSE a.uav_available_order_count / a.order_count END AS uav_available_ratio,
        a.avg_congestion_index,
        a.avg_saved_time_min,
        LEAST(a.avg_congestion_index / 10.0 * 100.0, 100.0) AS traffic_pressure_score,
        LEAST(GREATEST(a.avg_saved_time_min, 0.0) / 30.0 * 100.0, 100.0) AS uav_efficiency_score,
        (1.0 - (a.avg_weather_risk_level - 1.0) / 4.0) * 100.0 AS weather_safety_score,
        COALESCE(r.route_stability_score, 0.0) AS route_stability_score,
        (
            LEAST(a.avg_congestion_index / 10.0 * 100.0, 100.0) * 0.35
            + LEAST(GREATEST(a.avg_saved_time_min, 0.0) / 30.0 * 100.0, 100.0) * 0.30
            + ((1.0 - (a.avg_weather_risk_level - 1.0) / 4.0) * 100.0) * 0.20
            + COALESCE(r.route_stability_score, 0.0) * 0.15
        ) AS area_recommend_score,
        a.dt
    FROM dws_area_day_stats a
    LEFT JOIN (
        SELECT
            start_area_id AS area_id,
            dt,
            AVG(success_rate * 70.0 + (1.0 - (risk_level - 1.0) / 4.0) * 30.0) AS route_stability_score
        FROM dws_route_day_stats
        GROUP BY start_area_id, dt
    ) r ON a.area_id = r.area_id AND a.dt = r.dt
) s;

INSERT OVERWRITE TABLE ads_delivery_mode_compare PARTITION (dt)
SELECT
    area_id,
    area_name,
    avg_ground_time_min,
    avg_uav_time_min,
    avg_saved_time_min,
    CASE WHEN order_count = 0 THEN 0.0 ELSE uav_available_order_count / order_count END AS uav_available_ratio,
    dt
FROM dws_area_day_stats;

INSERT OVERWRITE TABLE ads_route_efficiency_rank PARTITION (dt)
SELECT
    route_id,
    start_area_name,
    end_area_name,
    flight_distance_km,
    avg_flight_time_min,
    success_rate,
    risk_level,
    route_order_count,
    flight_count,
    successful_flight_count,
    failed_flight_count,
    metric_source,
    success_rate * 70.0 + (1.0 - (risk_level - 1.0) / 4.0) * 30.0 AS route_stability_score,
    dt
FROM dws_route_day_stats;
