USE low_altitude_logistics;

MSCK REPAIR TABLE ods_traffic_flow;
MSCK REPAIR TABLE ods_delivery_order;
MSCK REPAIR TABLE ods_weather;
MSCK REPAIR TABLE ods_airspace_control;
MSCK REPAIR TABLE ods_uav_flight_record;

SHOW PARTITIONS ods_traffic_flow;
SHOW PARTITIONS ods_delivery_order;
SHOW PARTITIONS ods_weather;
SHOW PARTITIONS ods_airspace_control;
SHOW PARTITIONS ods_uav_flight_record;
