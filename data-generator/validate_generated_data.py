#!/usr/bin/env python3
"""Validate generated MVP CSV data."""

from __future__ import annotations

import argparse
import csv
from pathlib import Path


EXPECTED_HEADERS = {
    "dim_area.csv": [
        "area_id",
        "area_name",
        "district_name",
        "area_type",
        "center_lng",
        "center_lat",
        "population_level",
        "logistics_demand_level",
    ],
    "uav_route.csv": [
        "route_id",
        "start_area_id",
        "end_area_id",
        "start_point_name",
        "end_point_name",
        "flight_distance_km",
        "avg_flight_time_min",
        "success_rate",
        "risk_level",
        "max_payload_kg",
        "route_status",
    ],
    "traffic_flow.csv": [
        "traffic_id",
        "area_id",
        "road_id",
        "record_time",
        "time_slot",
        "vehicle_count",
        "avg_speed",
        "congestion_index",
        "event_type",
        "dt",
    ],
    "weather.csv": [
        "weather_id",
        "area_id",
        "record_time",
        "time_slot",
        "temperature_c",
        "wind_speed_mps",
        "visibility_km",
        "rainfall_mm",
        "weather_type",
        "weather_risk_level",
        "dt",
    ],
    "airspace_control.csv": [
        "control_id",
        "area_id",
        "control_type",
        "start_time",
        "end_time",
        "time_slot",
        "impact_level",
        "description",
        "dt",
    ],
    "delivery_order.csv": [
        "order_id",
        "start_area_id",
        "end_area_id",
        "route_id",
        "order_time",
        "time_slot",
        "goods_type",
        "weight_kg",
        "priority_level",
        "ground_distance_km",
        "ground_estimated_time_min",
        "uav_estimated_time_min",
        "uav_available",
        "order_status",
        "dt",
    ],
    "uav_flight_record.csv": [
        "flight_id",
        "order_id",
        "route_id",
        "departure_time",
        "arrival_time",
        "time_slot",
        "actual_flight_time_min",
        "payload_kg",
        "flight_status",
        "failure_reason",
        "dt",
    ],
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Validate generated CSV data.")
    parser.add_argument("--input-dir", default="../data-samples/raw", help="Generated CSV directory.")
    parser.add_argument(
        "--allow-anomalies",
        action="store_true",
        help="Allow intentionally injected dirty records and print warnings instead of failing on them.",
    )
    return parser.parse_args()


def read_csv(path: Path) -> list[dict]:
    with path.open("r", encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


def validate_headers(input_dir: Path) -> None:
    for filename, expected_header in EXPECTED_HEADERS.items():
        path = input_dir / filename
        if not path.exists():
            raise FileNotFoundError(f"Missing file: {path}")
        with path.open("r", encoding="utf-8", newline="") as file:
            reader = csv.reader(file)
            actual_header = next(reader)
        if actual_header != expected_header:
            raise ValueError(f"Header mismatch in {filename}: {actual_header}")


def report_issue(allow_anomalies: bool, message: str, issues: list[str]) -> None:
    if allow_anomalies:
        issues.append(message)
        return
    raise ValueError(message)


def validate_references(input_dir: Path, allow_anomalies: bool) -> None:
    areas = read_csv(input_dir / "dim_area.csv")
    routes = read_csv(input_dir / "uav_route.csv")
    traffic = read_csv(input_dir / "traffic_flow.csv")
    weather = read_csv(input_dir / "weather.csv")
    controls = read_csv(input_dir / "airspace_control.csv")
    orders = read_csv(input_dir / "delivery_order.csv")
    flights = read_csv(input_dir / "uav_flight_record.csv")

    issues: list[str] = []
    area_ids = {row["area_id"] for row in areas if row["area_id"]}
    route_ids = {row["route_id"] for row in routes if row["route_id"]}
    order_ids = {row["order_id"] for row in orders if row["order_id"]}

    for row in routes:
        if not row["route_id"]:
            report_issue(allow_anomalies, f"Missing route_id: {row}", issues)
        if row["start_area_id"] not in area_ids or row["end_area_id"] not in area_ids:
            report_issue(allow_anomalies, f"Invalid route area reference: {row}", issues)

    for row in traffic:
        if not row["traffic_id"]:
            report_issue(allow_anomalies, f"Missing traffic_id: {row}", issues)
        if row["area_id"] not in area_ids:
            report_issue(allow_anomalies, f"Invalid traffic area reference: {row}", issues)

    for row in weather:
        if not row["weather_id"]:
            report_issue(allow_anomalies, f"Missing weather_id: {row}", issues)
        if row["area_id"] not in area_ids:
            report_issue(allow_anomalies, f"Invalid weather area reference: {row}", issues)

    for row in controls:
        if not row["control_id"]:
            report_issue(allow_anomalies, f"Missing control_id: {row}", issues)
        if row["area_id"] not in area_ids:
            report_issue(allow_anomalies, f"Invalid airspace control area reference: {row}", issues)

    for row in orders:
        if not row["order_id"]:
            report_issue(allow_anomalies, f"Missing order_id: {row}", issues)
        if row["start_area_id"] not in area_ids or row["end_area_id"] not in area_ids:
            report_issue(allow_anomalies, f"Invalid order area reference: {row}", issues)
        if row["route_id"] and row["route_id"] not in route_ids:
            report_issue(allow_anomalies, f"Invalid order route reference: {row}", issues)
        if row["uav_available"] == "1" and not row["route_id"]:
            report_issue(allow_anomalies, f"UAV available order without route_id: {row}", issues)

    for row in flights:
        if not row["flight_id"]:
            report_issue(allow_anomalies, f"Missing flight_id: {row}", issues)
        if row["order_id"] not in order_ids:
            report_issue(allow_anomalies, f"Invalid flight order reference: {row}", issues)
        if row["route_id"] not in route_ids:
            report_issue(allow_anomalies, f"Invalid flight route reference: {row}", issues)

    if issues:
        print(f"Validation passed with intentionally allowed anomalies: {len(issues)} issue(s).")
        for issue in issues[:10]:
            print(f"- {issue}")
        if len(issues) > 10:
            print(f"- ... {len(issues) - 10} more issue(s)")
    else:
        print("Validation passed.")
    print(f"- dim_area.csv: {len(areas)} rows")
    print(f"- uav_route.csv: {len(routes)} rows")
    print(f"- traffic_flow.csv: {len(traffic)} rows")
    print(f"- weather.csv: {len(weather)} rows")
    print(f"- airspace_control.csv: {len(controls)} rows")
    print(f"- delivery_order.csv: {len(orders)} rows")
    print(f"- uav_flight_record.csv: {len(flights)} rows")


def main() -> None:
    args = parse_args()
    input_dir = Path(args.input_dir).resolve()
    validate_headers(input_dir)
    validate_references(input_dir, args.allow_anomalies)


if __name__ == "__main__":
    main()
