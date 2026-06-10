CREATE DATABASE IF NOT EXISTS low_altitude_logistics DEFAULT CHARACTER SET utf8mb4;

CREATE USER IF NOT EXISTS 'low_altitude_app'@'localhost' IDENTIFIED BY 'low_altitude_app_123';
GRANT ALL PRIVILEGES ON low_altitude_logistics.* TO 'low_altitude_app'@'localhost';
FLUSH PRIVILEGES;

USE low_altitude_logistics;

DROP TABLE IF EXISTS map_area_node;
CREATE TABLE map_area_node (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    area_id VARCHAR(32) NOT NULL,
    area_name VARCHAR(128) NOT NULL,
    district_name VARCHAR(64) NOT NULL,
    area_type VARCHAR(64) NOT NULL,
    center_lng DOUBLE NOT NULL,
    center_lat DOUBLE NOT NULL,
    population_level INT NOT NULL,
    logistics_demand_level INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_map_area_id (area_id),
    KEY idx_map_area_type (area_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS map_route_edge;
CREATE TABLE map_route_edge (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    route_id VARCHAR(32) NOT NULL,
    start_area_id VARCHAR(32) NOT NULL,
    end_area_id VARCHAR(32) NOT NULL,
    flight_distance_km DOUBLE NOT NULL,
    avg_flight_time_min DOUBLE NOT NULL,
    success_rate DOUBLE NOT NULL,
    risk_level INT NOT NULL,
    route_status VARCHAR(32) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_map_route_id (route_id),
    KEY idx_map_route_start (start_area_id),
    KEY idx_map_route_end (end_area_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS area_overall_recommendation;
CREATE TABLE area_overall_recommendation (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    area_id VARCHAR(32) NOT NULL,
    area_name VARCHAR(128) NOT NULL,
    area_type VARCHAR(64) NOT NULL,
    start_dt VARCHAR(20) NOT NULL,
    end_dt VARCHAR(20) NOT NULL,
    day_count BIGINT NOT NULL,
    total_order_count BIGINT NOT NULL,
    total_uav_available_order_count BIGINT NOT NULL,
    overall_uav_available_ratio DOUBLE NOT NULL,
    avg_congestion_index DOUBLE NOT NULL,
    avg_saved_time_min DOUBLE NOT NULL,
    avg_traffic_pressure_score DOUBLE NOT NULL,
    avg_uav_efficiency_score DOUBLE NOT NULL,
    avg_weather_safety_score DOUBLE NOT NULL,
    avg_route_stability_score DOUBLE NOT NULL,
    total_airspace_control_count BIGINT NOT NULL,
    total_airspace_forbidden_count BIGINT NOT NULL,
    avg_airspace_control_pressure_score DOUBLE NOT NULL,
    avg_airspace_safety_score DOUBLE NOT NULL,
    overall_recommend_score DOUBLE NOT NULL,
    overall_recommend_level VARCHAR(8) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_area_overall_score (overall_recommend_score),
    KEY idx_area_overall_area (area_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS area_recommendation;
CREATE TABLE area_recommendation (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    dt VARCHAR(20) NOT NULL,
    area_id VARCHAR(32) NOT NULL,
    area_name VARCHAR(128) NOT NULL,
    area_type VARCHAR(64) NOT NULL,
    order_count BIGINT NOT NULL,
    uav_available_order_count BIGINT NOT NULL,
    uav_available_ratio DOUBLE NOT NULL,
    avg_congestion_index DOUBLE NOT NULL,
    avg_saved_time_min DOUBLE NOT NULL,
    traffic_pressure_score DOUBLE NOT NULL,
    uav_efficiency_score DOUBLE NOT NULL,
    weather_safety_score DOUBLE NOT NULL,
    route_stability_score DOUBLE NOT NULL,
    airspace_control_count BIGINT NOT NULL DEFAULT 0,
    airspace_forbidden_count BIGINT NOT NULL DEFAULT 0,
    airspace_control_pressure_score DOUBLE NOT NULL DEFAULT 0,
    airspace_safety_score DOUBLE NOT NULL DEFAULT 100,
    area_recommend_score DOUBLE NOT NULL,
    recommend_level VARCHAR(8) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_area_rec_dt_score (dt, area_recommend_score),
    KEY idx_area_rec_area (area_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS area_time_slot_recommendation;
CREATE TABLE area_time_slot_recommendation (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    dt VARCHAR(20) NOT NULL,
    area_id VARCHAR(32) NOT NULL,
    area_name VARCHAR(128) NOT NULL,
    area_type VARCHAR(64) NOT NULL,
    time_slot VARCHAR(32) NOT NULL,
    order_count BIGINT NOT NULL,
    uav_available_order_count BIGINT NOT NULL,
    uav_available_ratio DOUBLE NOT NULL,
    avg_congestion_index DOUBLE NOT NULL,
    avg_saved_time_min DOUBLE NOT NULL,
    traffic_pressure_score DOUBLE NOT NULL,
    uav_efficiency_score DOUBLE NOT NULL,
    weather_safety_score DOUBLE NOT NULL,
    route_stability_score DOUBLE NOT NULL,
    airspace_control_count BIGINT NOT NULL DEFAULT 0,
    airspace_forbidden_count BIGINT NOT NULL DEFAULT 0,
    airspace_control_pressure_score DOUBLE NOT NULL DEFAULT 0,
    airspace_safety_score DOUBLE NOT NULL DEFAULT 100,
    time_slot_recommend_score DOUBLE NOT NULL,
    time_slot_recommend_level VARCHAR(8) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_area_slot_dt_score (dt, time_slot, time_slot_recommend_score),
    KEY idx_area_slot_area (area_id),
    KEY idx_area_slot_slot (time_slot)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS delivery_mode_compare;
CREATE TABLE delivery_mode_compare (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    dt VARCHAR(20) NOT NULL,
    area_id VARCHAR(32) NOT NULL,
    area_name VARCHAR(128) NOT NULL,
    avg_ground_time_min DOUBLE NOT NULL,
    avg_uav_time_min DOUBLE NOT NULL,
    avg_saved_time_min DOUBLE NOT NULL,
    uav_available_ratio DOUBLE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_delivery_compare_dt (dt),
    KEY idx_delivery_compare_area (area_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS route_efficiency_rank;
CREATE TABLE route_efficiency_rank (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    dt VARCHAR(20) NOT NULL,
    route_id VARCHAR(32) NOT NULL,
    start_area_name VARCHAR(128) NOT NULL,
    end_area_name VARCHAR(128) NOT NULL,
    flight_distance_km DOUBLE NOT NULL,
    avg_flight_time_min DOUBLE NOT NULL,
    success_rate DOUBLE NOT NULL,
    risk_level INT NOT NULL,
    route_order_count BIGINT NOT NULL,
    flight_count BIGINT NOT NULL DEFAULT 0,
    successful_flight_count BIGINT NOT NULL DEFAULT 0,
    failed_flight_count BIGINT NOT NULL DEFAULT 0,
    metric_source VARCHAR(32) NOT NULL,
    success_score DOUBLE NOT NULL,
    risk_safety_score DOUBLE NOT NULL,
    time_efficiency_score DOUBLE NOT NULL,
    flight_activity_score DOUBLE NOT NULL,
    data_confidence_score DOUBLE NOT NULL,
    route_stability_score DOUBLE NOT NULL,
    route_recommend_score DOUBLE NOT NULL,
    route_recommend_level VARCHAR(8) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    KEY idx_route_rank_dt_score (dt, route_recommend_score),
    KEY idx_route_rank_route (route_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
