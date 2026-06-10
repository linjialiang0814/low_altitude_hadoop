USE low_altitude_logistics;

SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT OVERWRITE TABLE dwd_dim_area
SELECT
    area_id,
    area_name,
    district_name,
    area_type,
    center_lng,
    center_lat,
    CASE
        WHEN population_level < 1 THEN 1
        WHEN population_level > 5 THEN 5
        ELSE population_level
    END AS population_level,
    CASE
        WHEN logistics_demand_level < 1 THEN 1
        WHEN logistics_demand_level > 5 THEN 5
        ELSE logistics_demand_level
    END AS logistics_demand_level
FROM ods_dim_area
WHERE area_id IS NOT NULL
  AND area_id <> ''
  AND area_name IS NOT NULL
  AND area_name <> ''
  AND district_name IS NOT NULL
  AND district_name <> ''
  AND area_type IN ('business', 'residential', 'industrial', 'hospital', 'campus', 'transport_hub')
  AND center_lng BETWEEN 113.7 AND 114.7
  AND center_lat BETWEEN 22.4 AND 22.9;

INSERT OVERWRITE TABLE dwd_uav_route
SELECT
    route_table.route_id,
    route_table.start_area_id,
    route_table.end_area_id,
    route_table.start_point_name,
    route_table.end_point_name,
    route_table.flight_distance_km,
    route_table.avg_flight_time_min,
    route_table.success_rate,
    route_table.risk_level,
    route_table.max_payload_kg,
    route_table.route_status
FROM ods_uav_route route_table
JOIN dwd_dim_area start_area ON route_table.start_area_id = start_area.area_id
JOIN dwd_dim_area end_area ON route_table.end_area_id = end_area.area_id
WHERE route_table.route_id IS NOT NULL
  AND route_table.route_id <> ''
  AND route_table.start_area_id <> route_table.end_area_id
  AND route_table.flight_distance_km > 0
  AND route_table.avg_flight_time_min > 0
  AND route_table.success_rate BETWEEN 0 AND 1
  AND route_table.risk_level BETWEEN 1 AND 5
  AND route_table.max_payload_kg > 0
  AND route_table.route_status IN ('active', 'limited', 'closed');

INSERT OVERWRITE TABLE dwd_traffic_flow PARTITION (dt)
SELECT
    traffic.traffic_id,
    traffic.area_id,
    traffic.road_id,
    traffic.record_time,
    traffic.time_slot,
    CASE WHEN traffic.vehicle_count < 0 THEN 0 ELSE traffic.vehicle_count END AS vehicle_count,
    CASE
        WHEN traffic.avg_speed < 0 THEN 0
        WHEN traffic.avg_speed > 120 THEN 120
        ELSE traffic.avg_speed
    END AS avg_speed,
    CASE
        WHEN traffic.congestion_index < 0 THEN 0
        WHEN traffic.congestion_index > 10 THEN 10
        ELSE traffic.congestion_index
    END AS congestion_index,
    traffic.event_type,
    traffic.dt
FROM ods_traffic_flow traffic
JOIN dwd_dim_area area ON traffic.area_id = area.area_id
WHERE traffic.traffic_id IS NOT NULL
  AND traffic.traffic_id <> ''
  AND traffic.time_slot IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
  AND traffic.event_type IN ('none', 'accident', 'construction', 'control', 'weather')
  AND traffic.record_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND SUBSTR(traffic.record_time, 1, 10) = traffic.dt;

INSERT OVERWRITE TABLE dwd_delivery_order PARTITION (dt)
SELECT
    orders.order_id,
    orders.start_area_id,
    orders.end_area_id,
    CASE WHEN route.route_id IS NOT NULL THEN orders.route_id ELSE '' END AS route_id,
    orders.order_time,
    orders.time_slot,
    orders.goods_type,
    CASE WHEN orders.weight_kg < 0 THEN 0 ELSE orders.weight_kg END AS weight_kg,
    CASE
        WHEN orders.priority_level < 1 THEN 1
        WHEN orders.priority_level > 5 THEN 5
        ELSE orders.priority_level
    END AS priority_level,
    CASE WHEN orders.ground_distance_km < 0 THEN 0 ELSE orders.ground_distance_km END AS ground_distance_km,
    CASE WHEN orders.ground_estimated_time_min < 0 THEN 0 ELSE orders.ground_estimated_time_min END AS ground_estimated_time_min,
    CASE WHEN orders.uav_estimated_time_min < 0 THEN NULL ELSE orders.uav_estimated_time_min END AS uav_estimated_time_min,
    CASE
        WHEN orders.uav_available = 1
          AND route.route_id IS NOT NULL
          AND orders.uav_estimated_time_min IS NOT NULL
          AND orders.uav_estimated_time_min >= 0 THEN 1
        ELSE 0
    END AS uav_available,
    orders.order_status,
    orders.dt
FROM ods_delivery_order orders
JOIN dwd_dim_area start_area ON orders.start_area_id = start_area.area_id
JOIN dwd_dim_area end_area ON orders.end_area_id = end_area.area_id
LEFT JOIN dwd_uav_route route ON orders.route_id = route.route_id
WHERE orders.order_id IS NOT NULL
  AND orders.order_id <> ''
  AND orders.time_slot IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
  AND orders.goods_type IN ('medicine', 'fresh_food', 'document', 'consumer_goods', 'emergency')
  AND orders.order_status IN ('completed', 'assigned', 'created', 'cancelled')
  AND orders.order_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND SUBSTR(orders.order_time, 1, 10) = orders.dt;

INSERT OVERWRITE TABLE dwd_weather PARTITION (dt)
SELECT
    weather.weather_id,
    weather.area_id,
    weather.record_time,
    weather.time_slot,
    weather.temperature_c,
    CASE WHEN weather.wind_speed_mps < 0 THEN 0 ELSE weather.wind_speed_mps END AS wind_speed_mps,
    CASE WHEN weather.visibility_km < 0 THEN 0 ELSE weather.visibility_km END AS visibility_km,
    CASE WHEN weather.rainfall_mm < 0 THEN 0 ELSE weather.rainfall_mm END AS rainfall_mm,
    weather.weather_type,
    CASE
        WHEN weather.weather_risk_level < 1 THEN 1
        WHEN weather.weather_risk_level > 5 THEN 5
        ELSE weather.weather_risk_level
    END AS weather_risk_level,
    weather.dt
FROM ods_weather weather
JOIN dwd_dim_area area ON weather.area_id = area.area_id
WHERE weather.weather_id IS NOT NULL
  AND weather.weather_id <> ''
  AND weather.time_slot IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
  AND weather.weather_type IN ('clear', 'cloudy', 'rain', 'fog', 'wind', 'storm')
  AND weather.record_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND SUBSTR(weather.record_time, 1, 10) = weather.dt;

INSERT OVERWRITE TABLE dwd_airspace_control PARTITION (dt)
SELECT
    control.control_id,
    control.area_id,
    control.control_type,
    control.start_time,
    control.end_time,
    control.time_slot,
    CASE
        WHEN control.impact_level < 1 THEN 1
        WHEN control.impact_level > 5 THEN 5
        ELSE control.impact_level
    END AS impact_level,
    control.description,
    control.dt
FROM ods_airspace_control control
JOIN dwd_dim_area area ON control.area_id = area.area_id
WHERE control.control_id IS NOT NULL
  AND control.control_id <> ''
  AND control.control_type IN ('limited', 'forbidden', 'temporary')
  AND control.time_slot IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
  AND control.start_time IS NOT NULL
  AND control.start_time <> ''
  AND control.end_time IS NOT NULL
  AND control.end_time <> ''
  AND control.start_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND control.end_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND SUBSTR(control.start_time, 1, 10) = control.dt
  AND control.end_time > control.start_time;

INSERT OVERWRITE TABLE dwd_uav_flight_record PARTITION (dt)
SELECT
    flight.flight_id,
    flight.order_id,
    flight.route_id,
    flight.departure_time,
    flight.arrival_time,
    flight.time_slot,
    flight.actual_flight_time_min,
    flight.payload_kg,
    flight.flight_status,
    flight.failure_reason,
    flight.dt
FROM ods_uav_flight_record flight
JOIN dwd_delivery_order orders ON flight.order_id = orders.order_id AND flight.dt = orders.dt
JOIN dwd_uav_route route ON flight.route_id = route.route_id
WHERE flight.flight_id IS NOT NULL
  AND flight.flight_id <> ''
  AND flight.departure_time IS NOT NULL
  AND flight.departure_time <> ''
  AND flight.departure_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  AND SUBSTR(flight.departure_time, 1, 10) = flight.dt
  AND (flight.arrival_time IS NULL
       OR flight.arrival_time = ''
       OR flight.arrival_time RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$')
  AND flight.time_slot IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
  AND flight.actual_flight_time_min > 0
  AND flight.payload_kg > 0
  AND flight.flight_status IN ('success', 'failed', 'cancelled')
  AND (flight.flight_status <> 'success'
       OR (flight.arrival_time IS NOT NULL
           AND flight.arrival_time <> ''
           AND flight.arrival_time > flight.departure_time));
