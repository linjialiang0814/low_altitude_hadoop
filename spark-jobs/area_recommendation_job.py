#!/usr/bin/env python3
"""Spark main analysis job for low-altitude logistics recommendations."""

from __future__ import annotations

import argparse

from pyspark.sql import DataFrame, SparkSession
from pyspark.sql import functions as F


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build Spark ADS analysis tables.")
    parser.add_argument("--database", default="low_altitude_logistics", help="Hive database name.")
    parser.add_argument("--mode", default="overwrite", choices=["overwrite", "append"], help="Write mode.")
    parser.add_argument("--dt", default="", help="Optional partition date, yyyy-MM-dd. Empty means all dates.")
    return parser.parse_args()


def create_spark() -> SparkSession:
    spark = (
        SparkSession.builder.appName("low-altitude-main-analysis")
        .enableHiveSupport()
        .getOrCreate()
    )
    spark.conf.set("hive.exec.dynamic.partition", "true")
    spark.conf.set("hive.exec.dynamic.partition.mode", "nonstrict")
    spark.conf.set("spark.sql.sources.partitionOverwriteMode", "dynamic")
    spark.conf.set("spark.sql.parquet.compression.codec", "snappy")
    spark.conf.set("spark.sql.sources.default", "parquet")
    return spark


def build_route_features(spark: SparkSession, route_stats: DataFrame) -> DataFrame:
    route_stats.createOrReplaceTempView("tmp_route_stats")
    return spark.sql(
        """
        WITH features AS (
            SELECT
                *,
                LEAST(GREATEST(success_rate, 0.0) * 100.0, 100.0) AS success_score,
                LEAST(GREATEST(1.0 - (risk_level - 1.0) / 4.0, 0.0) * 100.0, 100.0) AS risk_safety_score,
                LEAST(
                    GREATEST(
                        CASE WHEN avg_flight_time_min <= 0 THEN 0.0
                             ELSE flight_distance_km / avg_flight_time_min * 60.0 / 55.0 * 100.0
                        END,
                        0.0
                    ),
                    100.0
                ) AS time_efficiency_score,
                LEAST(COALESCE(flight_count, 0) / 10.0 * 100.0, 100.0) AS flight_activity_score,
                CASE
                    WHEN metric_source = 'flight_record'
                        THEN LEAST(50.0 + COALESCE(flight_count, 0) / 10.0 * 50.0, 100.0)
                    ELSE 30.0
                END AS data_confidence_score
            FROM tmp_route_stats
        ),
        scored AS (
            SELECT
                *,
                success_score * 0.70 + risk_safety_score * 0.30 AS route_stability_score,
                success_score * 0.35
                    + risk_safety_score * 0.20
                    + time_efficiency_score * 0.20
                    + flight_activity_score * 0.10
                    + data_confidence_score * 0.15 AS route_recommend_score
            FROM features
        )
        SELECT
            *,
            CASE
                WHEN route_recommend_score >= 80 THEN 'A'
                WHEN route_recommend_score >= 60 THEN 'B'
                WHEN route_recommend_score >= 40 THEN 'C'
                ELSE 'D'
            END AS route_recommend_level
        FROM scored
        """
    )


def build_route_stability(route_features: DataFrame) -> DataFrame:
    return (
        route_features
        .groupBy("start_area_id", "dt")
        .agg(F.avg("route_recommend_score").alias("route_stability_score"))
        .withColumnRenamed("start_area_id", "area_id")
    )


def build_airspace_safety(airspace_stats: DataFrame) -> DataFrame:
    return airspace_stats.select(
        "area_id",
        "dt",
        F.col("control_count").alias("airspace_control_count"),
        F.col("forbidden_count").alias("airspace_forbidden_count"),
        F.round(F.col("control_pressure_score"), 4).alias("airspace_control_pressure_score"),
        F.round(F.greatest(F.lit(0.0), F.lit(100.0) - F.col("control_pressure_score")), 4).alias(
            "airspace_safety_score"
        ),
    )


def build_area_recommendation(
    spark: SparkSession,
    area_stats: DataFrame,
    route_stability: DataFrame,
    airspace_safety: DataFrame,
) -> DataFrame:
    area_stats.createOrReplaceTempView("tmp_area_stats")
    route_stability.createOrReplaceTempView("tmp_route_stability")
    airspace_safety.createOrReplaceTempView("tmp_airspace_safety")

    return spark.sql(
        """
        WITH scored AS (
            SELECT
                a.dt,
                a.area_id,
                a.area_name,
                a.area_type,
                a.order_count,
                a.uav_available_order_count,
                CASE WHEN a.order_count = 0 THEN 0.0 ELSE a.uav_available_order_count / a.order_count END
                    AS uav_available_ratio,
                a.avg_congestion_index,
                a.avg_saved_time_min,
                LEAST(a.avg_congestion_index / 10.0 * 100.0, 100.0) AS traffic_pressure_score,
                LEAST(GREATEST(a.avg_saved_time_min, 0.0) / 30.0 * 100.0, 100.0) AS uav_efficiency_score,
                (1.0 - (a.avg_weather_risk_level - 1.0) / 4.0) * 100.0 AS weather_safety_score,
                COALESCE(r.route_stability_score, 0.0) AS route_stability_score,
                COALESCE(s.airspace_control_count, 0) AS airspace_control_count,
                COALESCE(s.airspace_forbidden_count, 0) AS airspace_forbidden_count,
                COALESCE(s.airspace_control_pressure_score, 0.0) AS airspace_control_pressure_score,
                COALESCE(s.airspace_safety_score, 100.0) AS airspace_safety_score
            FROM tmp_area_stats a
            LEFT JOIN tmp_route_stability r
              ON a.area_id = r.area_id AND a.dt = r.dt
            LEFT JOIN tmp_airspace_safety s
              ON a.area_id = s.area_id AND a.dt = s.dt
        ),
        weighted AS (
            SELECT
                *,
                traffic_pressure_score * 0.30
                + uav_efficiency_score * 0.25
                + weather_safety_score * 0.15
                + route_stability_score * 0.15
                + airspace_safety_score * 0.15 AS area_recommend_score
            FROM scored
        )
        SELECT
            dt,
            area_id,
            area_name,
            area_type,
            order_count,
            uav_available_order_count,
            ROUND(uav_available_ratio, 4) AS uav_available_ratio,
            ROUND(avg_congestion_index, 4) AS avg_congestion_index,
            ROUND(avg_saved_time_min, 4) AS avg_saved_time_min,
            ROUND(traffic_pressure_score, 4) AS traffic_pressure_score,
            ROUND(uav_efficiency_score, 4) AS uav_efficiency_score,
            ROUND(weather_safety_score, 4) AS weather_safety_score,
            ROUND(route_stability_score, 4) AS route_stability_score,
            airspace_control_count,
            airspace_forbidden_count,
            ROUND(airspace_control_pressure_score, 4) AS airspace_control_pressure_score,
            ROUND(airspace_safety_score, 4) AS airspace_safety_score,
            ROUND(area_recommend_score, 4) AS area_recommend_score,
            CASE
                WHEN area_recommend_score >= 80 THEN 'A'
                WHEN area_recommend_score >= 60 THEN 'B'
                WHEN area_recommend_score >= 40 THEN 'C'
                ELSE 'D'
            END AS recommend_level
        FROM weighted
        """
    )


def build_delivery_compare(area_stats: DataFrame) -> DataFrame:
    return area_stats.select(
        "dt",
        "area_id",
        "area_name",
        F.round("avg_ground_time_min", 4).alias("avg_ground_time_min"),
        F.round("avg_uav_time_min", 4).alias("avg_uav_time_min"),
        F.round("avg_saved_time_min", 4).alias("avg_saved_time_min"),
        F.round(
            F.when(F.col("order_count") == 0, F.lit(0.0)).otherwise(
                F.col("uav_available_order_count") / F.col("order_count")
            ),
            4,
        ).alias("uav_available_ratio"),
    )


def build_area_time_slot_recommendation(
    spark: SparkSession,
    area_time_slot_stats: DataFrame,
    route_stability: DataFrame,
) -> DataFrame:
    area_time_slot_stats.createOrReplaceTempView("tmp_area_time_slot_stats")
    route_stability.createOrReplaceTempView("tmp_route_stability")

    return spark.sql(
        """
        WITH scored AS (
            SELECT
                a.dt,
                a.area_id,
                a.area_name,
                a.area_type,
                a.time_slot,
                a.order_count,
                a.uav_available_order_count,
                CASE WHEN a.order_count = 0 THEN 0.0 ELSE a.uav_available_order_count / a.order_count END
                    AS uav_available_ratio,
                a.avg_congestion_index,
                a.avg_saved_time_min,
                LEAST(a.avg_congestion_index / 10.0 * 100.0, 100.0) AS traffic_pressure_score,
                LEAST(GREATEST(a.avg_saved_time_min, 0.0) / 30.0 * 100.0, 100.0) AS uav_efficiency_score,
                (1.0 - (a.avg_weather_risk_level - 1.0) / 4.0) * 100.0 AS weather_safety_score,
                COALESCE(r.route_stability_score, 0.0) AS route_stability_score,
                a.control_count AS airspace_control_count,
                a.forbidden_count AS airspace_forbidden_count,
                a.control_pressure_score AS airspace_control_pressure_score,
                GREATEST(0.0, 100.0 - a.control_pressure_score) AS airspace_safety_score
            FROM tmp_area_time_slot_stats a
            LEFT JOIN tmp_route_stability r
              ON a.area_id = r.area_id AND a.dt = r.dt
        ),
        weighted AS (
            SELECT
                *,
                traffic_pressure_score * 0.30
                + uav_efficiency_score * 0.25
                + weather_safety_score * 0.15
                + route_stability_score * 0.15
                + airspace_safety_score * 0.15 AS time_slot_recommend_score
            FROM scored
        )
        SELECT
            dt,
            area_id,
            area_name,
            area_type,
            time_slot,
            order_count,
            uav_available_order_count,
            ROUND(uav_available_ratio, 4) AS uav_available_ratio,
            ROUND(avg_congestion_index, 4) AS avg_congestion_index,
            ROUND(avg_saved_time_min, 4) AS avg_saved_time_min,
            ROUND(traffic_pressure_score, 4) AS traffic_pressure_score,
            ROUND(uav_efficiency_score, 4) AS uav_efficiency_score,
            ROUND(weather_safety_score, 4) AS weather_safety_score,
            ROUND(route_stability_score, 4) AS route_stability_score,
            airspace_control_count,
            airspace_forbidden_count,
            ROUND(airspace_control_pressure_score, 4) AS airspace_control_pressure_score,
            ROUND(airspace_safety_score, 4) AS airspace_safety_score,
            ROUND(time_slot_recommend_score, 4) AS time_slot_recommend_score,
            CASE
                WHEN time_slot_recommend_score >= 80 THEN 'A'
                WHEN time_slot_recommend_score >= 60 THEN 'B'
                WHEN time_slot_recommend_score >= 40 THEN 'C'
                ELSE 'D'
            END AS time_slot_recommend_level
        FROM weighted
        """
    )


def build_route_rank(route_features: DataFrame) -> DataFrame:
    return route_features.select(
        "dt",
        "route_id",
        "start_area_name",
        "end_area_name",
        F.round("flight_distance_km", 4).alias("flight_distance_km"),
        F.round("avg_flight_time_min", 4).alias("avg_flight_time_min"),
        F.round("success_rate", 4).alias("success_rate"),
        "risk_level",
        "route_order_count",
        "flight_count",
        "successful_flight_count",
        "failed_flight_count",
        "metric_source",
        F.round("success_score", 4).alias("success_score"),
        F.round("risk_safety_score", 4).alias("risk_safety_score"),
        F.round("time_efficiency_score", 4).alias("time_efficiency_score"),
        F.round("flight_activity_score", 4).alias("flight_activity_score"),
        F.round("data_confidence_score", 4).alias("data_confidence_score"),
        F.round("route_stability_score", 4).alias("route_stability_score"),
        F.round("route_recommend_score", 4).alias("route_recommend_score"),
        "route_recommend_level",
    )


def build_area_overall_recommendation(spark: SparkSession, area_recommendation: DataFrame) -> DataFrame:
    area_recommendation.createOrReplaceTempView("tmp_area_recommendation")
    return spark.sql(
        """
        WITH overall AS (
            SELECT
                area_id,
                area_name,
                area_type,
                MIN(dt) AS start_dt,
                MAX(dt) AS end_dt,
                COUNT(DISTINCT dt) AS day_count,
                SUM(order_count) AS total_order_count,
                SUM(uav_available_order_count) AS total_uav_available_order_count,
                AVG(avg_congestion_index) AS avg_congestion_index,
                AVG(avg_saved_time_min) AS avg_saved_time_min,
                AVG(traffic_pressure_score) AS avg_traffic_pressure_score,
                AVG(uav_efficiency_score) AS avg_uav_efficiency_score,
                AVG(weather_safety_score) AS avg_weather_safety_score,
                AVG(route_stability_score) AS avg_route_stability_score,
                SUM(airspace_control_count) AS total_airspace_control_count,
                SUM(airspace_forbidden_count) AS total_airspace_forbidden_count,
                AVG(airspace_control_pressure_score) AS avg_airspace_control_pressure_score,
                AVG(airspace_safety_score) AS avg_airspace_safety_score,
                AVG(area_recommend_score) AS overall_recommend_score
            FROM tmp_area_recommendation
            GROUP BY area_id, area_name, area_type
        )
        SELECT
            area_id,
            area_name,
            area_type,
            start_dt,
            end_dt,
            day_count,
            total_order_count,
            total_uav_available_order_count,
            ROUND(
                CASE WHEN total_order_count = 0 THEN 0.0
                     ELSE total_uav_available_order_count / total_order_count
                END,
                4
            ) AS overall_uav_available_ratio,
            ROUND(avg_congestion_index, 4) AS avg_congestion_index,
            ROUND(avg_saved_time_min, 4) AS avg_saved_time_min,
            ROUND(avg_traffic_pressure_score, 4) AS avg_traffic_pressure_score,
            ROUND(avg_uav_efficiency_score, 4) AS avg_uav_efficiency_score,
            ROUND(avg_weather_safety_score, 4) AS avg_weather_safety_score,
            ROUND(avg_route_stability_score, 4) AS avg_route_stability_score,
            total_airspace_control_count,
            total_airspace_forbidden_count,
            ROUND(avg_airspace_control_pressure_score, 4) AS avg_airspace_control_pressure_score,
            ROUND(avg_airspace_safety_score, 4) AS avg_airspace_safety_score,
            ROUND(overall_recommend_score, 4) AS overall_recommend_score,
            CASE
                WHEN overall_recommend_score >= 80 THEN 'A'
                WHEN overall_recommend_score >= 60 THEN 'B'
                WHEN overall_recommend_score >= 40 THEN 'C'
                ELSE 'D'
            END AS overall_recommend_level
        FROM overall
        """
    )


def filter_dt(df: DataFrame, dt: str) -> DataFrame:
    if not dt:
        return df
    return df.where(F.col("dt") == F.lit(dt))


def table_exists(spark: SparkSession, table_name: str) -> bool:
    return spark.catalog.tableExists(table_name)


def table_columns(spark: SparkSession, table_name: str) -> list[str]:
    return [column.name for column in spark.catalog.listColumns(table_name)]


def write_table(df: DataFrame, table_name: str, mode: str, dt: str = "") -> None:
    df.sparkSession.sql("SET hive.exec.dynamic.partition=true")
    df.sparkSession.sql("SET hive.exec.dynamic.partition.mode=nonstrict")
    if table_exists(df.sparkSession, table_name):
        if mode == "overwrite" and not dt:
            df.sparkSession.sql(f"DROP TABLE IF EXISTS {table_name}")
            df.write.mode(mode).format("parquet").partitionBy("dt").saveAsTable(table_name)
            return
        existing_columns = table_columns(df.sparkSession, table_name)
        if mode == "overwrite" and set(existing_columns) != set(df.columns):
            df.sparkSession.sql(f"DROP TABLE IF EXISTS {table_name}")
            df.write.mode(mode).format("parquet").partitionBy("dt").saveAsTable(table_name)
            return
        ordered = df.select(*existing_columns)
        if dt and mode == "overwrite":
            df.sparkSession.sql(f"ALTER TABLE {table_name} DROP IF EXISTS PARTITION (dt='{dt}')")
            ordered.write.mode("append").insertInto(table_name)
        else:
            ordered.write.mode(mode).insertInto(table_name, overwrite=(mode == "overwrite"))
    else:
        df.write.mode(mode).format("parquet").partitionBy("dt").saveAsTable(table_name)


def write_plain_table(df: DataFrame, table_name: str, mode: str) -> None:
    if table_exists(df.sparkSession, table_name):
        if mode == "overwrite":
            df.sparkSession.sql(f"DROP TABLE IF EXISTS {table_name}")
            df.write.mode(mode).format("parquet").saveAsTable(table_name)
            return
        existing_columns = table_columns(df.sparkSession, table_name)
        if mode == "overwrite" and set(existing_columns) != set(df.columns):
            df.sparkSession.sql(f"DROP TABLE IF EXISTS {table_name}")
            df.write.mode(mode).format("parquet").saveAsTable(table_name)
            return
        df.select(*existing_columns).write.mode(mode).insertInto(table_name, overwrite=(mode == "overwrite"))
    else:
        df.write.mode(mode).format("parquet").saveAsTable(table_name)


def main() -> None:
    args = parse_args()
    spark = create_spark()
    spark.sql(f"USE {args.database}")

    area_stats = filter_dt(spark.table("dws_area_day_stats"), args.dt)
    area_time_slot_stats = filter_dt(spark.table("dws_area_time_slot_stats"), args.dt)
    route_stats = filter_dt(spark.table("dws_route_day_stats"), args.dt)
    airspace_stats = filter_dt(spark.table("dws_airspace_control_day_stats"), args.dt)

    route_features = build_route_features(spark, route_stats)
    route_stability = build_route_stability(route_features)
    airspace_safety = build_airspace_safety(airspace_stats)
    area_recommendation = build_area_recommendation(spark, area_stats, route_stability, airspace_safety)
    area_time_slot_recommendation = build_area_time_slot_recommendation(
        spark,
        area_time_slot_stats,
        route_stability,
    )
    delivery_compare = build_delivery_compare(area_stats)
    route_rank = build_route_rank(route_features)

    write_table(area_recommendation, "spark_ads_area_recommendation", args.mode, args.dt)
    write_table(area_time_slot_recommendation, "spark_ads_area_time_slot_recommendation", args.mode, args.dt)
    write_table(delivery_compare, "spark_ads_delivery_mode_compare", args.mode, args.dt)
    write_table(route_rank, "spark_ads_route_efficiency_rank", args.mode, args.dt)

    if not args.dt:
        area_overall_recommendation = build_area_overall_recommendation(spark, area_recommendation)
        write_plain_table(area_overall_recommendation, "spark_ads_area_overall_recommendation", args.mode)

    print("Spark analysis tables generated:")
    if args.dt:
        print(f"- partition dt: {args.dt}")
    for table in [
        "spark_ads_area_recommendation",
        "spark_ads_area_time_slot_recommendation",
        "spark_ads_delivery_mode_compare",
        "spark_ads_route_efficiency_rank",
    ]:
        count = spark.table(table).count()
        print(f"- {table}: {count} rows")
    if not args.dt:
        count = spark.table("spark_ads_area_overall_recommendation").count()
        print(f"- spark_ads_area_overall_recommendation: {count} rows")

    where_clause = f"WHERE dt = '{args.dt}'" if args.dt else ""
    order_clause = "ORDER BY area_recommend_score DESC" if args.dt else "ORDER BY area_recommend_score DESC, dt DESC"
    spark.sql(
        f"""
        SELECT
            dt,
            area_id,
            area_name,
            order_count,
            area_recommend_score,
            recommend_level
        FROM spark_ads_area_recommendation
        {where_clause}
        {order_clause}
        LIMIT 10
        """
    ).show(truncate=False)

    spark.sql(
        f"""
        SELECT
            dt,
            time_slot,
            area_id,
            area_name,
            order_count,
            time_slot_recommend_score,
            time_slot_recommend_level
        FROM spark_ads_area_time_slot_recommendation
        {where_clause}
        ORDER BY time_slot_recommend_score DESC, dt DESC
        LIMIT 10
        """
    ).show(truncate=False)

    spark.sql(
        f"""
        SELECT
            dt,
            route_id,
            flight_count,
            metric_source,
            success_score,
            risk_safety_score,
            time_efficiency_score,
            flight_activity_score,
            data_confidence_score,
            route_recommend_score,
            route_recommend_level
        FROM spark_ads_route_efficiency_rank
        {where_clause}
        ORDER BY route_recommend_score DESC, flight_count DESC
        LIMIT 10
        """
    ).show(truncate=False)

    if not args.dt:
        spark.sql(
            """
            SELECT
                area_id,
                area_name,
                day_count,
                total_order_count,
                overall_recommend_score,
                overall_recommend_level
            FROM spark_ads_area_overall_recommendation
            ORDER BY overall_recommend_score DESC
            LIMIT 10
            """
        ).show(truncate=False)

    spark.stop()


if __name__ == "__main__":
    main()
