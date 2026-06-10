USE low_altitude_logistics;

SET parquet.compression=SNAPPY;

DROP TABLE IF EXISTS dwd_data_quality_report;
CREATE TABLE dwd_data_quality_report (
    layer_name STRING,
    table_name STRING,
    dt STRING,
    rule_code STRING,
    rule_desc STRING,
    total_count BIGINT,
    abnormal_count BIGINT,
    abnormal_rate DOUBLE,
    severity STRING,
    report_time STRING
)
STORED AS PARQUET;

INSERT OVERWRITE TABLE dwd_data_quality_report
SELECT
    'ODS' AS layer_name,
    'ods_dim_area' AS table_name,
    '__all__' AS dt,
    'AREA_REQUIRED_FIELDS' AS rule_code,
    'area_id/name/district/type should not be empty' AS rule_desc,
    COUNT(*) AS total_count,
    SUM(CASE WHEN area_id IS NULL OR area_id = ''
              OR area_name IS NULL OR area_name = ''
              OR district_name IS NULL OR district_name = ''
              OR area_type IS NULL OR area_type = '' THEN 1 ELSE 0 END) AS abnormal_count,
    ROUND(SUM(CASE WHEN area_id IS NULL OR area_id = ''
                    OR area_name IS NULL OR area_name = ''
                    OR district_name IS NULL OR district_name = ''
                    OR area_type IS NULL OR area_type = '' THEN 1 ELSE 0 END) / COUNT(*), 4) AS abnormal_rate,
    'high' AS severity,
    CAST(current_timestamp() AS STRING) AS report_time
FROM ods_dim_area
UNION ALL
SELECT
    'ODS',
    'ods_dim_area',
    '__all__',
    'AREA_VALUE_RANGE',
    'coordinate and level fields should be in Shenzhen simulation range',
    COUNT(*),
    SUM(CASE WHEN center_lng < 113.7 OR center_lng > 114.7
              OR center_lat < 22.4 OR center_lat > 22.9
              OR population_level < 1 OR population_level > 5
              OR logistics_demand_level < 1 OR logistics_demand_level > 5 THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN center_lng < 113.7 OR center_lng > 114.7
                    OR center_lat < 22.4 OR center_lat > 22.9
                    OR population_level < 1 OR population_level > 5
                    OR logistics_demand_level < 1 OR logistics_demand_level > 5 THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_dim_area
UNION ALL
SELECT
    'ODS',
    'ods_uav_route',
    '__all__',
    'ROUTE_REQUIRED_FIELDS',
    'route_id/start_area_id/end_area_id should not be empty',
    COUNT(*),
    SUM(CASE WHEN route_id IS NULL OR route_id = ''
              OR start_area_id IS NULL OR start_area_id = ''
              OR end_area_id IS NULL OR end_area_id = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN route_id IS NULL OR route_id = ''
                    OR start_area_id IS NULL OR start_area_id = ''
                    OR end_area_id IS NULL OR end_area_id = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_route
UNION ALL
SELECT
    'ODS',
    'ods_uav_route',
    '__all__',
    'ROUTE_REFERENCE_VALIDITY',
    'route start/end area should exist and should not be the same',
    COUNT(*),
    SUM(CASE WHEN start_area_id = end_area_id
              OR start_area.area_id IS NULL
              OR end_area.area_id IS NULL THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN start_area_id = end_area_id
                    OR start_area.area_id IS NULL
                    OR end_area.area_id IS NULL THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_route route_table
LEFT JOIN ods_dim_area start_area ON route_table.start_area_id = start_area.area_id
LEFT JOIN ods_dim_area end_area ON route_table.end_area_id = end_area.area_id
UNION ALL
SELECT
    'ODS',
    'ods_uav_route',
    '__all__',
    'ROUTE_VALUE_RANGE',
    'route metrics and enum fields should be in valid range',
    COUNT(*),
    SUM(CASE WHEN flight_distance_km <= 0
              OR avg_flight_time_min <= 0
              OR success_rate < 0 OR success_rate > 1
              OR risk_level < 1 OR risk_level > 5
              OR max_payload_kg <= 0
              OR route_status NOT IN ('active', 'limited', 'closed') THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN flight_distance_km <= 0
                    OR avg_flight_time_min <= 0
                    OR success_rate < 0 OR success_rate > 1
                    OR risk_level < 1 OR risk_level > 5
                    OR max_payload_kg <= 0
                    OR route_status NOT IN ('active', 'limited', 'closed') THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_route
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    dt,
    'TRAFFIC_REQUIRED_FIELDS',
    'traffic_id/area_id/time fields should not be empty',
    COUNT(*),
    SUM(CASE WHEN traffic_id IS NULL OR traffic_id = ''
              OR area_id IS NULL OR area_id = ''
              OR record_time IS NULL OR record_time = ''
              OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN traffic_id IS NULL OR traffic_id = ''
                    OR area_id IS NULL OR area_id = ''
                    OR record_time IS NULL OR record_time = ''
                    OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_traffic_flow
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    traffic.dt,
    'TRAFFIC_REFERENCE_VALIDITY',
    'traffic area_id should exist in dim_area',
    COUNT(*),
    SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_traffic_flow traffic
LEFT JOIN ods_dim_area area ON traffic.area_id = area.area_id
GROUP BY traffic.dt
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    dt,
    'TRAFFIC_VALUE_RANGE',
    'traffic numeric and enum fields should be in valid range',
    COUNT(*),
    SUM(CASE WHEN vehicle_count < 0
              OR avg_speed < 0 OR avg_speed > 120
              OR congestion_index < 0 OR congestion_index > 10
              OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
              OR event_type NOT IN ('none', 'accident', 'construction', 'control', 'weather') THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN vehicle_count < 0
                    OR avg_speed < 0 OR avg_speed > 120
                    OR congestion_index < 0 OR congestion_index > 10
                    OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
                    OR event_type NOT IN ('none', 'accident', 'construction', 'control', 'weather') THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_traffic_flow
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    dt,
    'ORDER_REQUIRED_FIELDS',
    'order_id/start_area_id/end_area_id/order_time/time_slot should not be empty',
    COUNT(*),
    SUM(CASE WHEN order_id IS NULL OR order_id = ''
              OR start_area_id IS NULL OR start_area_id = ''
              OR end_area_id IS NULL OR end_area_id = ''
              OR order_time IS NULL OR order_time = ''
              OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN order_id IS NULL OR order_id = ''
                    OR start_area_id IS NULL OR start_area_id = ''
                    OR end_area_id IS NULL OR end_area_id = ''
                    OR order_time IS NULL OR order_time = ''
                    OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_delivery_order
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    orders.dt,
    'ORDER_REFERENCE_VALIDITY',
    'order area and route references should be valid',
    COUNT(*),
    SUM(CASE WHEN start_area.area_id IS NULL
              OR end_area.area_id IS NULL
              OR (orders.route_id IS NOT NULL AND orders.route_id <> '' AND route.route_id IS NULL) THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN start_area.area_id IS NULL
                    OR end_area.area_id IS NULL
                    OR (orders.route_id IS NOT NULL AND orders.route_id <> '' AND route.route_id IS NULL) THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_delivery_order orders
LEFT JOIN ods_dim_area start_area ON orders.start_area_id = start_area.area_id
LEFT JOIN ods_dim_area end_area ON orders.end_area_id = end_area.area_id
LEFT JOIN ods_uav_route route ON orders.route_id = route.route_id
GROUP BY orders.dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    dt,
    'ORDER_VALUE_RANGE',
    'order numeric, enum and consistency fields should be valid',
    COUNT(*),
    SUM(CASE WHEN weight_kg < 0
              OR priority_level < 1 OR priority_level > 5
              OR ground_distance_km < 0
              OR ground_estimated_time_min < 0
              OR uav_estimated_time_min < 0
              OR uav_available NOT IN (0, 1)
              OR (uav_available = 1 AND (route_id IS NULL OR route_id = '' OR uav_estimated_time_min IS NULL))
              OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
              OR goods_type NOT IN ('medicine', 'fresh_food', 'document', 'consumer_goods', 'emergency')
              OR order_status NOT IN ('completed', 'assigned', 'created', 'cancelled') THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN weight_kg < 0
                    OR priority_level < 1 OR priority_level > 5
                    OR ground_distance_km < 0
                    OR ground_estimated_time_min < 0
                    OR uav_estimated_time_min < 0
                    OR uav_available NOT IN (0, 1)
                    OR (uav_available = 1 AND (route_id IS NULL OR route_id = '' OR uav_estimated_time_min IS NULL))
                    OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
                    OR goods_type NOT IN ('medicine', 'fresh_food', 'document', 'consumer_goods', 'emergency')
                    OR order_status NOT IN ('completed', 'assigned', 'created', 'cancelled') THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_delivery_order
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    dt,
    'WEATHER_REQUIRED_FIELDS',
    'weather_id/area_id/record_time/time_slot should not be empty',
    COUNT(*),
    SUM(CASE WHEN weather_id IS NULL OR weather_id = ''
              OR area_id IS NULL OR area_id = ''
              OR record_time IS NULL OR record_time = ''
              OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN weather_id IS NULL OR weather_id = ''
                    OR area_id IS NULL OR area_id = ''
                    OR record_time IS NULL OR record_time = ''
                    OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_weather
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    weather.dt,
    'WEATHER_REFERENCE_VALIDITY',
    'weather area_id should exist in dim_area',
    COUNT(*),
    SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_weather weather
LEFT JOIN ods_dim_area area ON weather.area_id = area.area_id
GROUP BY weather.dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    dt,
    'WEATHER_VALUE_RANGE',
    'weather numeric and enum fields should be in valid range',
    COUNT(*),
    SUM(CASE WHEN temperature_c < -10 OR temperature_c > 45
              OR wind_speed_mps < 0 OR wind_speed_mps > 30
              OR visibility_km < 0 OR visibility_km > 30
              OR rainfall_mm < 0 OR rainfall_mm > 200
              OR weather_risk_level < 1 OR weather_risk_level > 5
              OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
              OR weather_type NOT IN ('clear', 'cloudy', 'rain', 'fog', 'wind', 'storm') THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN temperature_c < -10 OR temperature_c > 45
                    OR wind_speed_mps < 0 OR wind_speed_mps > 30
                    OR visibility_km < 0 OR visibility_km > 30
                    OR rainfall_mm < 0 OR rainfall_mm > 200
                    OR weather_risk_level < 1 OR weather_risk_level > 5
                    OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
                    OR weather_type NOT IN ('clear', 'cloudy', 'rain', 'fog', 'wind', 'storm') THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_weather
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    dt,
    'AIRSPACE_REQUIRED_FIELDS',
    'control_id/area_id/type/time fields should not be empty',
    COUNT(*),
    SUM(CASE WHEN control_id IS NULL OR control_id = ''
              OR area_id IS NULL OR area_id = ''
              OR control_type IS NULL OR control_type = ''
              OR start_time IS NULL OR start_time = ''
              OR end_time IS NULL OR end_time = ''
              OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN control_id IS NULL OR control_id = ''
                    OR area_id IS NULL OR area_id = ''
                    OR control_type IS NULL OR control_type = ''
                    OR start_time IS NULL OR start_time = ''
                    OR end_time IS NULL OR end_time = ''
                    OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_airspace_control
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    control.dt,
    'AIRSPACE_REFERENCE_VALIDITY',
    'airspace control area_id should exist in dim_area',
    COUNT(*),
    SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN area.area_id IS NULL THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_airspace_control control
LEFT JOIN ods_dim_area area ON control.area_id = area.area_id
GROUP BY control.dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    dt,
    'AIRSPACE_VALUE_RANGE',
    'control type, time slot, impact level and time range should be valid',
    COUNT(*),
    SUM(CASE WHEN control_type NOT IN ('limited', 'forbidden', 'temporary')
              OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
              OR impact_level < 1 OR impact_level > 5
              OR end_time <= start_time THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN control_type NOT IN ('limited', 'forbidden', 'temporary')
                    OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
                    OR impact_level < 1 OR impact_level > 5
                    OR end_time <= start_time THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_airspace_control
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_dim_area',
    '__all__',
    'AREA_DUPLICATE_KEY',
    'area_id should be unique',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT COUNT(*) AS total_count FROM ods_dim_area
) total
LEFT JOIN (
    SELECT SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT area_id, COUNT(*) AS cnt
        FROM ods_dim_area
        WHERE area_id IS NOT NULL AND area_id <> ''
        GROUP BY area_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
) dup ON 1 = 1
UNION ALL
SELECT
    'ODS',
    'ods_uav_route',
    '__all__',
    'ROUTE_DUPLICATE_KEY',
    'route_id should be unique',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT COUNT(*) AS total_count FROM ods_uav_route
) total
LEFT JOIN (
    SELECT SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT route_id, COUNT(*) AS cnt
        FROM ods_uav_route
        WHERE route_id IS NOT NULL AND route_id <> ''
        GROUP BY route_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
) dup ON 1 = 1
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    total.dt,
    'TRAFFIC_DUPLICATE_KEY',
    'traffic_id should be unique within dt',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT dt, COUNT(*) AS total_count FROM ods_traffic_flow GROUP BY dt
) total
LEFT JOIN (
    SELECT dt, SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT dt, traffic_id, COUNT(*) AS cnt
        FROM ods_traffic_flow
        WHERE traffic_id IS NOT NULL AND traffic_id <> ''
        GROUP BY dt, traffic_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
    GROUP BY dt
) dup ON total.dt = dup.dt
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    dt,
    'TRAFFIC_TIME_FORMAT',
    'record_time should match yyyy-MM-dd HH:mm:ss',
    COUNT(*),
    SUM(CASE WHEN record_time IS NULL
              OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN record_time IS NULL
                    OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_traffic_flow
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_traffic_flow',
    dt,
    'TRAFFIC_DT_CONSISTENCY',
    'record_time date should be equal to partition dt',
    COUNT(*),
    SUM(CASE WHEN record_time IS NULL
              OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
              OR SUBSTR(record_time, 1, 10) <> dt THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN record_time IS NULL
                    OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
                    OR SUBSTR(record_time, 1, 10) <> dt THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_traffic_flow
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    total.dt,
    'ORDER_DUPLICATE_KEY',
    'order_id should be unique within dt',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT dt, COUNT(*) AS total_count FROM ods_delivery_order GROUP BY dt
) total
LEFT JOIN (
    SELECT dt, SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT dt, order_id, COUNT(*) AS cnt
        FROM ods_delivery_order
        WHERE order_id IS NOT NULL AND order_id <> ''
        GROUP BY dt, order_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
    GROUP BY dt
) dup ON total.dt = dup.dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    dt,
    'ORDER_TIME_FORMAT',
    'order_time should match yyyy-MM-dd HH:mm:ss',
    COUNT(*),
    SUM(CASE WHEN order_time IS NULL
              OR order_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN order_time IS NULL
                    OR order_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_delivery_order
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_delivery_order',
    dt,
    'ORDER_DT_CONSISTENCY',
    'order_time date should be equal to partition dt',
    COUNT(*),
    SUM(CASE WHEN order_time IS NULL
              OR order_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
              OR SUBSTR(order_time, 1, 10) <> dt THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN order_time IS NULL
                    OR order_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
                    OR SUBSTR(order_time, 1, 10) <> dt THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_delivery_order
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    total.dt,
    'WEATHER_DUPLICATE_KEY',
    'weather_id should be unique within dt',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT dt, COUNT(*) AS total_count FROM ods_weather GROUP BY dt
) total
LEFT JOIN (
    SELECT dt, SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT dt, weather_id, COUNT(*) AS cnt
        FROM ods_weather
        WHERE weather_id IS NOT NULL AND weather_id <> ''
        GROUP BY dt, weather_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
    GROUP BY dt
) dup ON total.dt = dup.dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    dt,
    'WEATHER_TIME_FORMAT',
    'record_time should match yyyy-MM-dd HH:mm:ss',
    COUNT(*),
    SUM(CASE WHEN record_time IS NULL
              OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN record_time IS NULL
                    OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_weather
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_weather',
    dt,
    'WEATHER_DT_CONSISTENCY',
    'record_time date should be equal to partition dt',
    COUNT(*),
    SUM(CASE WHEN record_time IS NULL
              OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
              OR SUBSTR(record_time, 1, 10) <> dt THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN record_time IS NULL
                    OR record_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
                    OR SUBSTR(record_time, 1, 10) <> dt THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_weather
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    total.dt,
    'AIRSPACE_DUPLICATE_KEY',
    'control_id should be unique within dt',
    total.total_count,
    COALESCE(dup.abnormal_count, 0),
    CASE WHEN total.total_count = 0 THEN 0.0 ELSE ROUND(COALESCE(dup.abnormal_count, 0) / total.total_count, 4) END,
    'high',
    CAST(current_timestamp() AS STRING)
FROM (
    SELECT dt, COUNT(*) AS total_count FROM ods_airspace_control GROUP BY dt
) total
LEFT JOIN (
    SELECT dt, SUM(cnt - 1) AS abnormal_count
    FROM (
        SELECT dt, control_id, COUNT(*) AS cnt
        FROM ods_airspace_control
        WHERE control_id IS NOT NULL AND control_id <> ''
        GROUP BY dt, control_id
        HAVING COUNT(*) > 1
    ) duplicate_keys
    GROUP BY dt
) dup ON total.dt = dup.dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    dt,
    'AIRSPACE_TIME_FORMAT',
    'start_time and end_time should match yyyy-MM-dd HH:mm:ss',
    COUNT(*),
    SUM(CASE WHEN start_time IS NULL
              OR end_time IS NULL
              OR start_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
              OR end_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN start_time IS NULL
                    OR end_time IS NULL
                    OR start_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
                    OR end_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_airspace_control
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_airspace_control',
    dt,
    'AIRSPACE_DT_CONSISTENCY',
    'start_time date should be equal to partition dt',
    COUNT(*),
    SUM(CASE WHEN start_time IS NULL
              OR start_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
              OR SUBSTR(start_time, 1, 10) <> dt THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN start_time IS NULL
                    OR start_time NOT RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
                    OR SUBSTR(start_time, 1, 10) <> dt THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_airspace_control
GROUP BY dt
UNION ALL
SELECT
    'DWD',
    'dwd_traffic_flow',
    dt,
    'DWD_TRAFFIC_RETAINED',
    'DWD traffic retained rows after required-field filtering and numeric correction',
    COUNT(*),
    0,
    0.0,
    'info',
    CAST(current_timestamp() AS STRING)
FROM dwd_traffic_flow
GROUP BY dt
UNION ALL
SELECT
    'DWD',
    'dwd_delivery_order',
    dt,
    'DWD_ORDER_RETAINED',
    'DWD delivery order retained rows after required-field filtering and numeric correction',
    COUNT(*),
    0,
    0.0,
    'info',
    CAST(current_timestamp() AS STRING)
FROM dwd_delivery_order
GROUP BY dt
UNION ALL
SELECT
    'DWD',
    'dwd_weather',
    dt,
    'DWD_WEATHER_RETAINED',
    'DWD weather retained rows after required-field filtering and numeric correction',
    COUNT(*),
    0,
    0.0,
    'info',
    CAST(current_timestamp() AS STRING)
FROM dwd_weather
GROUP BY dt
UNION ALL
SELECT
    'DWD',
    'dwd_airspace_control',
    dt,
    'DWD_AIRSPACE_RETAINED',
    'DWD airspace control retained rows after required-field filtering and enum validation',
    COUNT(*),
    0,
    0.0,
    'info',
    CAST(current_timestamp() AS STRING)
FROM dwd_airspace_control
GROUP BY dt;

INSERT INTO TABLE dwd_data_quality_report
SELECT
    'ODS',
    'ods_uav_flight_record',
    dt,
    'FLIGHT_REQUIRED_FIELDS',
    'flight_id/order_id/route_id/departure_time/time_slot should not be empty',
    COUNT(*),
    SUM(CASE WHEN flight_id IS NULL OR flight_id = ''
              OR order_id IS NULL OR order_id = ''
              OR route_id IS NULL OR route_id = ''
              OR departure_time IS NULL OR departure_time = ''
              OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN flight_id IS NULL OR flight_id = ''
                    OR order_id IS NULL OR order_id = ''
                    OR route_id IS NULL OR route_id = ''
                    OR departure_time IS NULL OR departure_time = ''
                    OR time_slot IS NULL OR time_slot = '' THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_flight_record
GROUP BY dt
UNION ALL
SELECT
    'ODS',
    'ods_uav_flight_record',
    flight.dt,
    'FLIGHT_REFERENCE_VALIDITY',
    'flight order_id and route_id should exist',
    COUNT(*),
    SUM(CASE WHEN orders.order_id IS NULL OR route.route_id IS NULL THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN orders.order_id IS NULL OR route.route_id IS NULL THEN 1 ELSE 0 END) / COUNT(*), 4),
    'high',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_flight_record flight
LEFT JOIN ods_delivery_order orders ON flight.order_id = orders.order_id AND flight.dt = orders.dt
LEFT JOIN ods_uav_route route ON flight.route_id = route.route_id
GROUP BY flight.dt
UNION ALL
SELECT
    'ODS',
    'ods_uav_flight_record',
    dt,
    'FLIGHT_VALUE_RANGE',
    'flight metrics, enum and successful arrival time should be valid',
    COUNT(*),
    SUM(CASE WHEN actual_flight_time_min <= 0
              OR payload_kg <= 0
              OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
              OR flight_status NOT IN ('success', 'failed', 'cancelled')
              OR (flight_status = 'success' AND (arrival_time IS NULL OR arrival_time = '' OR arrival_time <= departure_time)) THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN actual_flight_time_min <= 0
                    OR payload_kg <= 0
                    OR time_slot NOT IN ('early_morning', 'morning_peak', 'daytime', 'evening_peak', 'night')
                    OR flight_status NOT IN ('success', 'failed', 'cancelled')
                    OR (flight_status = 'success' AND (arrival_time IS NULL OR arrival_time = '' OR arrival_time <= departure_time)) THEN 1 ELSE 0 END) / COUNT(*), 4),
    'medium',
    CAST(current_timestamp() AS STRING)
FROM ods_uav_flight_record
GROUP BY dt
UNION ALL
SELECT
    'DWD',
    'dwd_uav_flight_record',
    dt,
    'DWD_FLIGHT_RETAINED',
    'DWD flight records retained after reference, time and metric validation',
    COUNT(*),
    0,
    0.0,
    'info',
    CAST(current_timestamp() AS STRING)
FROM dwd_uav_flight_record
GROUP BY dt;

SELECT
    layer_name,
    table_name,
    dt,
    rule_code,
    total_count,
    abnormal_count,
    abnormal_rate,
    severity
FROM dwd_data_quality_report
ORDER BY table_name, dt, rule_code;
