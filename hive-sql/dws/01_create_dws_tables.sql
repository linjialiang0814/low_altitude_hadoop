USE low_altitude_logistics;

SET parquet.compression=SNAPPY;

DROP TABLE IF EXISTS dws_area_day_stats;
CREATE TABLE dws_area_day_stats (
    area_id STRING,
    area_name STRING,
    area_type STRING,
    order_count BIGINT,
    uav_available_order_count BIGINT,
    avg_ground_time_min DOUBLE,
    avg_uav_time_min DOUBLE,
    avg_saved_time_min DOUBLE,
    avg_congestion_index DOUBLE,
    avg_speed DOUBLE,
    avg_weather_risk_level DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS dws_route_day_stats;
CREATE TABLE dws_route_day_stats (
    route_id STRING,
    start_area_id STRING,
    end_area_id STRING,
    start_area_name STRING,
    end_area_name STRING,
    flight_distance_km DOUBLE,
    avg_flight_time_min DOUBLE,
    success_rate DOUBLE,
    risk_level INT,
    route_status STRING,
    route_order_count BIGINT,
    flight_count BIGINT,
    successful_flight_count BIGINT,
    failed_flight_count BIGINT,
    metric_source STRING
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS dws_airspace_control_day_stats;
CREATE TABLE dws_airspace_control_day_stats (
    area_id STRING,
    area_name STRING,
    area_type STRING,
    control_count BIGINT,
    limited_count BIGINT,
    forbidden_count BIGINT,
    temporary_count BIGINT,
    avg_impact_level DOUBLE,
    max_impact_level INT,
    control_pressure_score DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS dws_area_time_slot_stats;
CREATE TABLE dws_area_time_slot_stats (
    area_id STRING,
    area_name STRING,
    area_type STRING,
    time_slot STRING,
    order_count BIGINT,
    uav_available_order_count BIGINT,
    avg_ground_time_min DOUBLE,
    avg_uav_time_min DOUBLE,
    avg_saved_time_min DOUBLE,
    avg_congestion_index DOUBLE,
    avg_speed DOUBLE,
    avg_weather_risk_level DOUBLE,
    control_count BIGINT,
    forbidden_count BIGINT,
    avg_control_impact_level DOUBLE,
    control_pressure_score DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS dws_airspace_control_time_slot_stats;
CREATE TABLE dws_airspace_control_time_slot_stats (
    area_id STRING,
    area_name STRING,
    area_type STRING,
    time_slot STRING,
    control_count BIGINT,
    limited_count BIGINT,
    forbidden_count BIGINT,
    temporary_count BIGINT,
    avg_impact_level DOUBLE,
    max_impact_level INT,
    control_pressure_score DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;
