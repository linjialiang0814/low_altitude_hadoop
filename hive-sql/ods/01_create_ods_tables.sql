USE low_altitude_logistics;

DROP TABLE IF EXISTS ods_dim_area;
CREATE EXTERNAL TABLE ods_dim_area (
    area_id STRING,
    area_name STRING,
    district_name STRING,
    area_type STRING,
    center_lng DOUBLE,
    center_lat DOUBLE,
    population_level INT,
    logistics_demand_level INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/dim_area'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_uav_route;
CREATE EXTERNAL TABLE ods_uav_route (
    route_id STRING,
    start_area_id STRING,
    end_area_id STRING,
    start_point_name STRING,
    end_point_name STRING,
    flight_distance_km DOUBLE,
    avg_flight_time_min DOUBLE,
    success_rate DOUBLE,
    risk_level INT,
    max_payload_kg DOUBLE,
    route_status STRING
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/uav_route'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_traffic_flow;
CREATE EXTERNAL TABLE ods_traffic_flow (
    traffic_id STRING,
    area_id STRING,
    road_id STRING,
    record_time STRING,
    time_slot STRING,
    vehicle_count INT,
    avg_speed DOUBLE,
    congestion_index DOUBLE,
    event_type STRING
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/traffic_flow'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_delivery_order;
CREATE EXTERNAL TABLE ods_delivery_order (
    order_id STRING,
    start_area_id STRING,
    end_area_id STRING,
    route_id STRING,
    order_time STRING,
    time_slot STRING,
    goods_type STRING,
    weight_kg DOUBLE,
    priority_level INT,
    ground_distance_km DOUBLE,
    ground_estimated_time_min DOUBLE,
    uav_estimated_time_min DOUBLE,
    uav_available INT,
    order_status STRING
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/delivery_order'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_weather;
CREATE EXTERNAL TABLE ods_weather (
    weather_id STRING,
    area_id STRING,
    record_time STRING,
    time_slot STRING,
    temperature_c DOUBLE,
    wind_speed_mps DOUBLE,
    visibility_km DOUBLE,
    rainfall_mm DOUBLE,
    weather_type STRING,
    weather_risk_level INT
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/weather'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_airspace_control;
CREATE EXTERNAL TABLE ods_airspace_control (
    control_id STRING,
    area_id STRING,
    control_type STRING,
    start_time STRING,
    end_time STRING,
    time_slot STRING,
    impact_level INT,
    description STRING
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/airspace_control'
TBLPROPERTIES ('skip.header.line.count'='1');

DROP TABLE IF EXISTS ods_uav_flight_record;
CREATE EXTERNAL TABLE ods_uav_flight_record (
    flight_id STRING,
    order_id STRING,
    route_id STRING,
    departure_time STRING,
    arrival_time STRING,
    time_slot STRING,
    actual_flight_time_min DOUBLE,
    payload_kg DOUBLE,
    flight_status STRING,
    failure_reason STRING
)
PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/low_altitude/ods/uav_flight_record'
TBLPROPERTIES ('skip.header.line.count'='1');
