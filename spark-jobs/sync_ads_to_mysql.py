#!/usr/bin/env python3
"""Sync Spark ADS Hive tables to MySQL result tables."""

from __future__ import annotations

import argparse

from pyspark.sql import DataFrame, SparkSession
from pyspark.sql import functions as F


TABLE_MAPPINGS = {
    "map_area_node": {
        "source": "dwd_dim_area",
        "columns": [
            "area_id",
            "area_name",
            "district_name",
            "area_type",
            "center_lng",
            "center_lat",
            "population_level",
            "logistics_demand_level",
        ],
    },
    "map_route_edge": {
        "source": "dwd_uav_route",
        "columns": [
            "route_id",
            "start_area_id",
            "end_area_id",
            "flight_distance_km",
            "avg_flight_time_min",
            "success_rate",
            "risk_level",
            "route_status",
        ],
    },
    "area_overall_recommendation": {
        "source": "spark_ads_area_overall_recommendation",
        "columns": [
            "area_id",
            "area_name",
            "area_type",
            "start_dt",
            "end_dt",
            "day_count",
            "total_order_count",
            "total_uav_available_order_count",
            "overall_uav_available_ratio",
            "avg_congestion_index",
            "avg_saved_time_min",
            "avg_traffic_pressure_score",
            "avg_uav_efficiency_score",
            "avg_weather_safety_score",
            "avg_route_stability_score",
            "total_airspace_control_count",
            "total_airspace_forbidden_count",
            "avg_airspace_control_pressure_score",
            "avg_airspace_safety_score",
            "overall_recommend_score",
            "overall_recommend_level",
        ],
    },
    "area_recommendation": {
        "source": "spark_ads_area_recommendation",
        "columns": [
            "dt",
            "area_id",
            "area_name",
            "area_type",
            "order_count",
            "uav_available_order_count",
            "uav_available_ratio",
            "avg_congestion_index",
            "avg_saved_time_min",
            "traffic_pressure_score",
            "uav_efficiency_score",
            "weather_safety_score",
            "route_stability_score",
            "airspace_control_count",
            "airspace_forbidden_count",
            "airspace_control_pressure_score",
            "airspace_safety_score",
            "area_recommend_score",
            "recommend_level",
        ],
    },
    "area_time_slot_recommendation": {
        "source": "spark_ads_area_time_slot_recommendation",
        "columns": [
            "dt",
            "area_id",
            "area_name",
            "area_type",
            "time_slot",
            "order_count",
            "uav_available_order_count",
            "uav_available_ratio",
            "avg_congestion_index",
            "avg_saved_time_min",
            "traffic_pressure_score",
            "uav_efficiency_score",
            "weather_safety_score",
            "route_stability_score",
            "airspace_control_count",
            "airspace_forbidden_count",
            "airspace_control_pressure_score",
            "airspace_safety_score",
            "time_slot_recommend_score",
            "time_slot_recommend_level",
        ],
    },
    "delivery_mode_compare": {
        "source": "spark_ads_delivery_mode_compare",
        "columns": [
            "dt",
            "area_id",
            "area_name",
            "avg_ground_time_min",
            "avg_uav_time_min",
            "avg_saved_time_min",
            "uav_available_ratio",
        ],
    },
    "route_efficiency_rank": {
        "source": "spark_ads_route_efficiency_rank",
        "columns": [
            "dt",
            "route_id",
            "start_area_name",
            "end_area_name",
            "flight_distance_km",
            "avg_flight_time_min",
            "success_rate",
            "risk_level",
            "route_order_count",
            "flight_count",
            "successful_flight_count",
            "failed_flight_count",
            "metric_source",
            "success_score",
            "risk_safety_score",
            "time_efficiency_score",
            "flight_activity_score",
            "data_confidence_score",
            "route_stability_score",
            "route_recommend_score",
            "route_recommend_level",
        ],
    },
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Sync Spark ADS Hive tables to MySQL.")
    parser.add_argument("--hive-database", default="low_altitude_logistics", help="Hive database.")
    parser.add_argument(
        "--mysql-url",
        default="jdbc:mysql://localhost:3306/low_altitude_logistics?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai",
        help="MySQL JDBC URL.",
    )
    parser.add_argument("--mysql-user", default="low_altitude_app", help="MySQL user.")
    parser.add_argument("--mysql-password", default="low_altitude_app_123", help="MySQL password.")
    parser.add_argument("--mode", default="overwrite", choices=["overwrite", "append"], help="JDBC write mode.")
    return parser.parse_args()


def create_spark() -> SparkSession:
    return (
        SparkSession.builder.appName("low-altitude-sync-ads-to-mysql")
        .enableHiveSupport()
        .getOrCreate()
    )


def prepare_for_mysql(df: DataFrame, columns: list[str]) -> DataFrame:
    selected = df.select(*columns)
    for column_name, dtype in selected.dtypes:
        if dtype.startswith("decimal"):
            selected = selected.withColumn(column_name, F.col(column_name).cast("double"))
    return selected


def write_mysql(df: DataFrame, table_name: str, args: argparse.Namespace) -> None:
    (
        df.write.format("jdbc")
        .mode(args.mode)
        .option("url", args.mysql_url)
        .option("dbtable", table_name)
        .option("user", args.mysql_user)
        .option("password", args.mysql_password)
        .option("driver", "com.mysql.cj.jdbc.Driver")
        .option("truncate", "true")
        .save()
    )


def main() -> None:
    args = parse_args()
    spark = create_spark()
    spark.sql(f"USE {args.hive_database}")

    for target_table, mapping in TABLE_MAPPINGS.items():
        source_table = mapping["source"]
        columns = mapping["columns"]
        if not spark.catalog.tableExists(source_table):
            print(f"Skipping {source_table}: source table does not exist")
            continue
        print(f"Syncing {source_table} -> MySQL {target_table}")
        source_df = spark.table(source_table)
        output_df = prepare_for_mysql(source_df, columns)
        row_count = output_df.count()
        write_mysql(output_df, target_table, args)
        print(f"- wrote {row_count} rows to {target_table}")

    spark.stop()


if __name__ == "__main__":
    main()
