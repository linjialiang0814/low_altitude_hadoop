USE low_altitude_logistics;

SET parquet.compression=SNAPPY;

DROP TABLE IF EXISTS ads_area_recommendation;
CREATE TABLE ads_area_recommendation (
    area_id STRING,
    area_name STRING,
    area_type STRING,
    order_count BIGINT,
    uav_available_order_count BIGINT,
    uav_available_ratio DOUBLE,
    avg_congestion_index DOUBLE,
    avg_saved_time_min DOUBLE,
    traffic_pressure_score DOUBLE,
    uav_efficiency_score DOUBLE,
    weather_safety_score DOUBLE,
    route_stability_score DOUBLE,
    area_recommend_score DOUBLE,
    recommend_level STRING
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS ads_delivery_mode_compare;
CREATE TABLE ads_delivery_mode_compare (
    area_id STRING,
    area_name STRING,
    avg_ground_time_min DOUBLE,
    avg_uav_time_min DOUBLE,
    avg_saved_time_min DOUBLE,
    uav_available_ratio DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;

DROP TABLE IF EXISTS ads_route_efficiency_rank;
CREATE TABLE ads_route_efficiency_rank (
    route_id STRING,
    start_area_name STRING,
    end_area_name STRING,
    flight_distance_km DOUBLE,
    avg_flight_time_min DOUBLE,
    success_rate DOUBLE,
    risk_level INT,
    route_order_count BIGINT,
    flight_count BIGINT,
    successful_flight_count BIGINT,
    failed_flight_count BIGINT,
    metric_source STRING,
    route_stability_score DOUBLE
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET;
