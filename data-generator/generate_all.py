#!/usr/bin/env python3
"""Generate Shenzhen low-altitude logistics MVP sample data."""

from __future__ import annotations

import argparse
import csv
import math
import random
from dataclasses import dataclass
from datetime import datetime, timedelta
from pathlib import Path

try:
    from faker import Faker
except ImportError:  # Faker is optional for this generator.
    Faker = None


TIME_SLOTS = [
    ("early_morning", 5),
    ("morning_peak", 8),
    ("daytime", 13),
    ("evening_peak", 18),
    ("night", 21),
]

GOODS_TYPES = ["medicine", "fresh_food", "document", "consumer_goods", "emergency"]
WEATHER_TYPES = ["clear", "cloudy", "rain", "fog", "wind"]
EVENT_TYPES = ["none", "none", "none", "accident", "construction", "control", "weather"]
CONTROL_TYPES = ["limited", "forbidden", "temporary"]
CONTROL_DESCRIPTIONS = {
    "limited": ["low-altitude corridor capacity limit", "temporary altitude restriction", "dense activity area limit"],
    "forbidden": ["major event no-fly area", "airport protection zone", "emergency no-fly control"],
    "temporary": ["temporary public event control", "short-term inspection mission", "weather-related temporary control"],
}
FLIGHT_FAILURE_REASONS = ["weather", "airspace_control", "equipment", "payload", "route_congestion"]

SHENZHEN_AREAS = [
    ("A001", "Nanshan Science Park", "Nanshan", "industrial", 113.9437, 22.5405, 5, 5),
    ("A002", "Shenzhen Bay Headquarters", "Nanshan", "business", 113.9587, 22.5153, 5, 5),
    ("A003", "Futian CBD", "Futian", "business", 114.0550, 22.5431, 5, 5),
    ("A004", "Huaqiangbei Commercial Area", "Futian", "business", 114.0850, 22.5454, 5, 4),
    ("A005", "Luohu Port", "Luohu", "transport_hub", 114.1178, 22.5329, 5, 4),
    ("A006", "Shenzhen North Railway Station", "Longhua", "transport_hub", 114.0292, 22.6090, 5, 5),
    ("A007", "Baoan International Airport", "Baoan", "transport_hub", 113.8107, 22.6393, 4, 5),
    ("A008", "Qianhai Cooperation Zone", "Nanshan", "business", 113.8831, 22.5165, 4, 5),
    ("A009", "Longgang Universiade Center", "Longgang", "residential", 114.2120, 22.6932, 4, 3),
    ("A010", "Pingshan High-tech Zone", "Pingshan", "industrial", 114.3502, 22.7088, 3, 4),
    ("A011", "Yantian Port", "Yantian", "transport_hub", 114.2655, 22.5846, 3, 4),
    ("A012", "Guangming Science City", "Guangming", "campus", 113.9358, 22.7488, 3, 4),
    ("A013", "Shenzhen People's Hospital", "Luohu", "hospital", 114.1266, 22.5535, 5, 5),
    ("A014", "Shenzhen University Town", "Nanshan", "campus", 113.9721, 22.5946, 4, 3),
]

DISTRICT_WEATHER_BIAS = {
    "Yantian": {"wind": 1.35, "rain": 1.25},
    "Baoan": {"wind": 1.25, "rain": 1.05},
    "Pingshan": {"fog": 1.20, "rain": 1.10},
}


@dataclass(frozen=True)
class Area:
    area_id: str
    area_name: str
    district_name: str
    area_type: str
    center_lng: float
    center_lat: float
    population_level: int
    logistics_demand_level: int


@dataclass(frozen=True)
class Route:
    route_id: str
    start_area_id: str
    end_area_id: str
    start_point_name: str
    end_point_name: str
    flight_distance_km: float
    avg_flight_time_min: float
    success_rate: float
    risk_level: int
    max_payload_kg: float
    route_status: str


@dataclass(frozen=True)
class AirspaceControl:
    control_id: str
    area_id: str
    control_type: str
    start_time: str
    end_time: str
    time_slot: str
    impact_level: int
    description: str
    dt: str


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Generate Shenzhen project MVP CSV data.")
    parser.add_argument("--start-date", default="2026-05-20", help="Start date, yyyy-MM-dd.")
    parser.add_argument("--days", type=int, default=1, help="Number of days to generate.")
    parser.add_argument("--areas", type=int, default=12, help="Number of Shenzhen areas to use.")
    parser.add_argument("--routes", type=int, default=30, help="Number of UAV routes.")
    parser.add_argument("--orders-per-day", type=int, default=1000, help="Delivery orders per day.")
    parser.add_argument("--controls-per-day", type=int, default=18, help="Airspace control records per day.")
    parser.add_argument("--seed", type=int, default=20260520, help="Random seed.")
    parser.add_argument(
        "--anomaly-rate",
        type=float,
        default=0.0,
        help="Inject controllable dirty data into fact tables. Recommended range: 0.00-0.05.",
    )
    parser.add_argument(
        "--anomaly-seed",
        type=int,
        default=20260521,
        help="Random seed used only for anomaly injection.",
    )
    parser.add_argument(
        "--output-dir",
        default="../data-samples/raw",
        help="Output directory for generated CSV files.",
    )
    return parser.parse_args()


def clamp_rate(rate: float) -> float:
    return max(0.0, min(0.25, rate))


def make_faker(seed: int):
    if Faker is None:
        return None
    fake = Faker("zh_CN")
    fake.seed_instance(seed)
    return fake


def write_csv(path: Path, rows: list[dict], fieldnames: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def date_range(start_date: str, days: int) -> list[datetime]:
    base = datetime.strptime(start_date, "%Y-%m-%d")
    return [base + timedelta(days=offset) for offset in range(days)]


def haversine_km(lng1: float, lat1: float, lng2: float, lat2: float) -> float:
    radius = 6371.0088
    lng1_rad, lat1_rad, lng2_rad, lat2_rad = map(math.radians, [lng1, lat1, lng2, lat2])
    d_lng = lng2_rad - lng1_rad
    d_lat = lat2_rad - lat1_rad
    a = math.sin(d_lat / 2) ** 2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(d_lng / 2) ** 2
    return radius * 2 * math.asin(math.sqrt(a))


def generate_areas(count: int) -> list[Area]:
    selected = SHENZHEN_AREAS[: min(count, len(SHENZHEN_AREAS))]
    return [
        Area(
            area_id=area_id,
            area_name=area_name,
            district_name=district_name,
            area_type=area_type,
            center_lng=center_lng,
            center_lat=center_lat,
            population_level=population_level,
            logistics_demand_level=logistics_demand_level,
        )
        for area_id, area_name, district_name, area_type, center_lng, center_lat, population_level, logistics_demand_level in selected
    ]


def station_name(fake, area: Area) -> str:
    suffixes = ["UAV Station", "Low-altitude Hub", "Drone Port", "Logistics Node"]
    if fake is None:
        return f"{area.area_name} {random.choice(suffixes)}"
    company = fake.company()
    return f"{area.area_name} {company} {random.choice(suffixes)}"


def route_risk_by_area(start: Area, end: Area, distance: float) -> int:
    risk = 1
    if distance > 18:
        risk += 1
    if start.area_type == "transport_hub" or end.area_type == "transport_hub":
        risk += 1
    if start.district_name in {"Yantian", "Baoan"} or end.district_name in {"Yantian", "Baoan"}:
        risk += 1
    if start.area_type == "hospital" or end.area_type == "hospital":
        risk = max(1, risk - 1)
    return max(1, min(5, risk + random.choice([0, 0, 0, 1])))


def generate_routes(areas: list[Area], route_count: int, fake) -> list[Route]:
    routes: list[Route] = []
    used_pairs: set[tuple[str, str]] = set()
    preferred_types = {"business", "hospital", "transport_hub", "industrial"}
    attempts = 0

    while len(routes) < route_count and attempts < route_count * 40:
        attempts += 1
        start, end = random.sample(areas, 2)
        pair = (start.area_id, end.area_id)
        if pair in used_pairs:
            continue
        if len(routes) < route_count * 0.75 and not (
            start.area_type in preferred_types or end.area_type in preferred_types
        ):
            continue
        used_pairs.add(pair)

        direct_distance = haversine_km(start.center_lng, start.center_lat, end.center_lng, end.center_lat)
        flight_distance = round(direct_distance * random.uniform(1.03, 1.15), 2)
        speed_kmh = random.uniform(34.0, 58.0)
        flight_time = round(flight_distance / speed_kmh * 60 + random.uniform(3.0, 6.0), 2)
        risk_level = route_risk_by_area(start, end, flight_distance)
        success_rate = round(max(0.70, random.uniform(0.94, 0.992) - (risk_level - 1) * 0.035), 4)
        status = random.choices(
            ["active", "limited", "closed"],
            weights=[82 if risk_level <= 3 else 58, 15 if risk_level <= 3 else 34, 3 if risk_level <= 3 else 8],
            k=1,
        )[0]

        routes.append(
            Route(
                route_id=f"R{len(routes) + 1:03d}",
                start_area_id=start.area_id,
                end_area_id=end.area_id,
                start_point_name=station_name(fake, start),
                end_point_name=station_name(fake, end),
                flight_distance_km=flight_distance,
                avg_flight_time_min=flight_time,
                success_rate=success_rate,
                risk_level=risk_level,
                max_payload_kg=round(random.uniform(3.0, 8.0), 1),
                route_status=status,
            )
        )

    return routes


def slot_congestion_bonus(slot: str) -> float:
    return {
        "early_morning": -1.2,
        "morning_peak": 2.8,
        "daytime": 0.6,
        "evening_peak": 2.6,
        "night": -0.4,
    }[slot]


def generate_traffic(areas: list[Area], dates: list[datetime]) -> list[dict]:
    rows: list[dict] = []
    for date in dates:
        dt = date.strftime("%Y-%m-%d")
        for area in areas:
            for slot, hour in TIME_SLOTS:
                area_bonus = area.population_level * 0.55 + area.logistics_demand_level * 0.40
                hub_bonus = 0.8 if area.area_type in {"business", "transport_hub"} else 0.0
                congestion = min(10.0, max(0.4, random.gauss(area_bonus + slot_congestion_bonus(slot) + hub_bonus, 0.75)))
                avg_speed = max(7.0, 64.0 - congestion * 5.2 + random.uniform(-3.0, 3.0))
                vehicle_count = int(55 + congestion * 26 + area.population_level * 8 + random.randint(-15, 30))
                event_type = random.choice(EVENT_TYPES if congestion > 6.2 else ["none", "none", "weather"])
                record_time = date.replace(hour=hour, minute=random.choice([0, 15, 30, 45]))
                rows.append(
                    {
                        "traffic_id": f"TF{dt.replace('-', '')}{len(rows) + 1:06d}",
                        "area_id": area.area_id,
                        "road_id": "",
                        "record_time": record_time.strftime("%Y-%m-%d %H:%M:%S"),
                        "time_slot": slot,
                        "vehicle_count": max(0, vehicle_count),
                        "avg_speed": round(avg_speed, 2),
                        "congestion_index": round(congestion, 2),
                        "event_type": event_type,
                        "dt": dt,
                    }
                )
    return rows


def choose_weather_type(area: Area, daily_weather: str) -> str:
    if random.random() < 0.65:
        return daily_weather
    weights = {"clear": 34, "cloudy": 30, "rain": 17, "fog": 8, "wind": 11}
    for weather_type, factor in DISTRICT_WEATHER_BIAS.get(area.district_name, {}).items():
        weights[weather_type] = int(weights[weather_type] * factor)
    return random.choices(list(weights.keys()), weights=list(weights.values()), k=1)[0]


def generate_weather(areas: list[Area], dates: list[datetime]) -> list[dict]:
    rows: list[dict] = []
    for date in dates:
        dt = date.strftime("%Y-%m-%d")
        daily_weather = random.choices(WEATHER_TYPES, weights=[36, 30, 18, 7, 9], k=1)[0]
        for area in areas:
            for slot, hour in TIME_SLOTS:
                weather_type = choose_weather_type(area, daily_weather)
                rainfall = 0.0
                wind_speed = random.uniform(1.2, 5.2)
                visibility = random.uniform(6.0, 13.0)

                if weather_type == "rain":
                    rainfall = random.uniform(1.0, 14.0)
                    visibility -= random.uniform(1.0, 3.5)
                elif weather_type == "fog":
                    visibility = random.uniform(1.0, 5.0)
                elif weather_type == "wind":
                    wind_speed = random.uniform(7.0, 14.5)
                if area.district_name in {"Yantian", "Baoan"}:
                    wind_speed += random.uniform(0.2, 1.3)

                risk = 1
                if wind_speed >= 9:
                    risk += 2
                elif wind_speed >= 5.8:
                    risk += 1
                if rainfall >= 9:
                    risk += 2
                elif rainfall > 0:
                    risk += 1
                if visibility < 3:
                    risk += 2
                elif visibility < 6:
                    risk += 1
                risk = min(5, risk)

                record_time = date.replace(hour=hour, minute=0)
                rows.append(
                    {
                        "weather_id": f"W{dt.replace('-', '')}{len(rows) + 1:06d}",
                        "area_id": area.area_id,
                        "record_time": record_time.strftime("%Y-%m-%d %H:%M:%S"),
                        "time_slot": slot,
                        "temperature_c": round(random.uniform(20.0, 34.0), 1),
                        "wind_speed_mps": round(wind_speed, 2),
                        "visibility_km": round(max(0.5, visibility), 2),
                        "rainfall_mm": round(rainfall, 2),
                        "weather_type": weather_type,
                        "weather_risk_level": risk,
                        "dt": dt,
                    }
                )
    return rows


def control_type_for_area(area: Area) -> str:
    if area.area_type == "transport_hub":
        return random.choices(CONTROL_TYPES, weights=[42, 38, 20], k=1)[0]
    if area.area_type in {"business", "hospital"}:
        return random.choices(CONTROL_TYPES, weights=[56, 14, 30], k=1)[0]
    return random.choices(CONTROL_TYPES, weights=[62, 8, 30], k=1)[0]


def generate_airspace_controls(
    areas: list[Area],
    dates: list[datetime],
    controls_per_day: int,
) -> list[AirspaceControl]:
    rows: list[AirspaceControl] = []
    area_weights = [
        area.logistics_demand_level
        + (3 if area.area_type == "transport_hub" else 0)
        + (2 if area.area_type in {"business", "hospital"} else 0)
        for area in areas
    ]

    for date in dates:
        dt = date.strftime("%Y-%m-%d")
        daily_count = min(controls_per_day, max(0, len(areas) * len(TIME_SLOTS)))
        used_pairs: set[tuple[str, str]] = set()
        attempts = 0
        while len([row for row in rows if row.dt == dt]) < daily_count and attempts < daily_count * 20:
            attempts += 1
            area = random.choices(areas, weights=area_weights, k=1)[0]
            slot, base_hour = random.choice(TIME_SLOTS)
            pair = (area.area_id, slot)
            if pair in used_pairs:
                continue
            used_pairs.add(pair)

            control_type = control_type_for_area(area)
            start_time = date.replace(hour=base_hour, minute=random.choice([0, 15, 30]), second=0)
            duration_hours = random.choice([1, 2, 3, 4])
            end_time = start_time + timedelta(hours=duration_hours)
            base_impact = {"limited": 2, "temporary": 3, "forbidden": 5}[control_type]
            impact_level = max(1, min(5, base_impact + random.choice([-1, 0, 0, 1])))

            rows.append(
                AirspaceControl(
                    control_id=f"C{dt.replace('-', '')}{len(rows) + 1:06d}",
                    area_id=area.area_id,
                    control_type=control_type,
                    start_time=start_time.strftime("%Y-%m-%d %H:%M:%S"),
                    end_time=end_time.strftime("%Y-%m-%d %H:%M:%S"),
                    time_slot=slot,
                    impact_level=impact_level,
                    description=random.choice(CONTROL_DESCRIPTIONS[control_type]),
                    dt=dt,
                )
            )
    return rows


def build_route_lookup(routes: list[Route]) -> dict[tuple[str, str], Route]:
    return {(route.start_area_id, route.end_area_id): route for route in routes}


def weather_lookup_by_area_slot(weather: list[dict]) -> dict[tuple[str, str, str], int]:
    return {
        (row["area_id"], row["time_slot"], row["dt"]): int(row["weather_risk_level"])
        for row in weather
    }


def area_distance(start: Area, end: Area) -> float:
    return haversine_km(start.center_lng, start.center_lat, end.center_lng, end.center_lat)


def order_weight(goods_type: str) -> float:
    if goods_type == "document":
        return round(random.uniform(0.1, 1.2), 2)
    if goods_type == "medicine":
        return round(random.uniform(0.2, 3.5), 2)
    if goods_type == "emergency":
        return round(random.uniform(0.5, 5.0), 2)
    if goods_type == "fresh_food":
        return round(random.uniform(0.5, 6.0), 2)
    return round(random.uniform(0.3, 7.5), 2)


def generate_orders(
    areas: list[Area],
    routes: list[Route],
    dates: list[datetime],
    orders_per_day: int,
    weather: list[dict],
) -> list[dict]:
    rows: list[dict] = []
    route_lookup = build_route_lookup(routes)
    weather_risk_lookup = weather_lookup_by_area_slot(weather)
    area_weights = [
        area.logistics_demand_level * 1.6 + area.population_level + (1.2 if area.area_type in {"business", "hospital"} else 0)
        for area in areas
    ]

    for date in dates:
        dt = date.strftime("%Y-%m-%d")
        for _ in range(orders_per_day):
            start = random.choices(areas, weights=area_weights, k=1)[0]
            end_candidates = [area for area in areas if area.area_id != start.area_id]
            end_weights = [area.logistics_demand_level + (2 if area.area_type in {"hospital", "transport_hub"} else 1) for area in end_candidates]
            end = random.choices(end_candidates, weights=end_weights, k=1)[0]

            slot, base_hour = random.choices(TIME_SLOTS, weights=[5, 28, 32, 25, 10], k=1)[0]
            order_time = date.replace(hour=base_hour, minute=random.randint(0, 59), second=random.randint(0, 59))
            goods_type = random.choices(GOODS_TYPES, weights=[15, 21, 18, 37, 9], k=1)[0]
            weight = order_weight(goods_type)
            priority = 5 if goods_type in {"medicine", "emergency"} or end.area_type == "hospital" else random.randint(1, 4)

            direct_distance = area_distance(start, end)
            detour_factor = random.uniform(1.25, 1.95)
            if start.area_type == "transport_hub" or end.area_type == "transport_hub":
                detour_factor += 0.15
            ground_distance = round(max(1.0, direct_distance * detour_factor), 2)

            congestion_factor = 1 + max(0, slot_congestion_bonus(slot)) * 0.18 + start.population_level * 0.05
            ground_speed = random.uniform(20.0, 34.0)
            ground_time = round(ground_distance / ground_speed * 60 * congestion_factor + random.uniform(4.0, 10.0), 2)

            matched_route = route_lookup.get((start.area_id, end.area_id))
            uav_available = 0
            uav_time = ""
            route_id = ""
            if matched_route and matched_route.route_status != "closed" and weight <= matched_route.max_payload_kg:
                weather_risk = max(
                    weather_risk_lookup.get((start.area_id, slot, dt), 1),
                    weather_risk_lookup.get((end.area_id, slot, dt), 1),
                )
                if weather_risk <= 3 and matched_route.risk_level <= 4:
                    uav_available = 1
                    weather_delay = max(0, weather_risk - 1) * random.uniform(0.8, 2.2)
                    payload_delay = max(0, weight - 3.0) * random.uniform(0.2, 0.8)
                    uav_time = round(matched_route.avg_flight_time_min + weather_delay + payload_delay, 2)
                    route_id = matched_route.route_id

            rows.append(
                {
                    "order_id": f"O{dt.replace('-', '')}{len(rows) + 1:08d}",
                    "start_area_id": start.area_id,
                    "end_area_id": end.area_id,
                    "route_id": route_id,
                    "order_time": order_time.strftime("%Y-%m-%d %H:%M:%S"),
                    "time_slot": slot,
                    "goods_type": goods_type,
                    "weight_kg": weight,
                    "priority_level": priority,
                    "ground_distance_km": ground_distance,
                    "ground_estimated_time_min": ground_time,
                    "uav_estimated_time_min": uav_time,
                    "uav_available": uav_available,
                    "order_status": random.choices(["completed", "assigned", "created", "cancelled"], weights=[82, 8, 7, 3], k=1)[0],
                    "dt": dt,
                }
            )
    return rows


def generate_flight_records(
    orders: list[dict],
    routes: list[Route],
) -> list[dict]:
    rows: list[dict] = []
    routes_by_id = {route.route_id: route for route in routes}

    for order in orders:
        route_id = order["route_id"]
        if order["uav_available"] != 1 or not route_id or order["order_status"] != "completed":
            continue

        route = routes_by_id[route_id]
        departure_time = datetime.strptime(order["order_time"], "%Y-%m-%d %H:%M:%S") + timedelta(
            minutes=random.randint(4, 35)
        )
        is_success = random.random() <= route.success_rate
        flight_status = "success" if is_success else "failed"
        actual_time = round(
            float(order["uav_estimated_time_min"]) * random.uniform(0.90, 1.18)
            + (route.risk_level - 1) * random.uniform(0.1, 0.8),
            2,
        )
        arrival_time = departure_time + timedelta(minutes=actual_time) if is_success else None

        rows.append(
            {
                "flight_id": f"F{order['dt'].replace('-', '')}{len(rows) + 1:08d}",
                "order_id": order["order_id"],
                "route_id": route_id,
                "departure_time": departure_time.strftime("%Y-%m-%d %H:%M:%S"),
                "arrival_time": arrival_time.strftime("%Y-%m-%d %H:%M:%S") if arrival_time else "",
                "time_slot": order["time_slot"],
                "actual_flight_time_min": actual_time,
                "payload_kg": order["weight_kg"],
                "flight_status": flight_status,
                "failure_reason": "" if is_success else random.choice(FLIGHT_FAILURE_REASONS),
                "dt": order["dt"],
            }
        )
    return rows


def choose_indices(row_count: int, anomaly_rate: float, multiplier: float = 1.0) -> list[int]:
    count = int(row_count * anomaly_rate * multiplier)
    if count <= 0 or row_count <= 0:
        return []
    count = min(row_count, max(1, count))
    return random.sample(range(row_count), count)


def inject_area_anomalies(areas: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_area_id": 0, "invalid_coordinates": 0, "invalid_level": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(areas), anomaly_rate, 0.25):
        areas[index]["area_id"] = ""
        stats["missing_area_id"] += 1

    for index in choose_indices(len(areas), anomaly_rate, 0.40):
        areas[index]["center_lng"] = round(random.choice([112.0, 116.0, -1.0]), 6)
        areas[index]["center_lat"] = round(random.choice([20.0, 25.5, -1.0]), 6)
        stats["invalid_coordinates"] += 1

    for index in choose_indices(len(areas), anomaly_rate, 0.35):
        field = random.choice(["population_level", "logistics_demand_level"])
        areas[index][field] = random.choice([0, 6, -1])
        stats["invalid_level"] += 1

    return stats


def inject_route_anomalies(routes: list[dict], area_ids: list[str], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_route_id": 0, "invalid_area_reference": 0, "invalid_metric": 0, "invalid_status": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(routes), anomaly_rate, 0.40):
        routes[index]["route_id"] = ""
        stats["missing_route_id"] += 1

    for index in choose_indices(len(routes), anomaly_rate, 0.60):
        field = random.choice(["start_area_id", "end_area_id"])
        routes[index][field] = random.choice(["A999", "", f"A{random.randint(900, 999)}"])
        stats["invalid_area_reference"] += 1

    for index in choose_indices(len(routes), anomaly_rate, 1.0):
        field = random.choice(["flight_distance_km", "avg_flight_time_min", "success_rate", "risk_level", "max_payload_kg"])
        if field in {"flight_distance_km", "avg_flight_time_min", "max_payload_kg"}:
            routes[index][field] = random.choice([-1, 0, 999])
        elif field == "success_rate":
            routes[index][field] = random.choice([-0.2, 1.3])
        else:
            routes[index][field] = random.choice([0, 6])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(routes), anomaly_rate, 0.40):
        routes[index]["route_status"] = random.choice(["unknown", "", "maintenance"])
        stats["invalid_status"] += 1

    if area_ids and routes:
        for index in choose_indices(len(routes), anomaly_rate, 0.20):
            routes[index]["start_area_id"] = random.choice(area_ids)
            routes[index]["end_area_id"] = routes[index]["start_area_id"]
            stats["invalid_area_reference"] += 1

    return stats


def inject_traffic_anomalies(traffic: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_key": 0, "invalid_area_reference": 0, "invalid_metric": 0, "invalid_enum": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(traffic), anomaly_rate, 0.50):
        traffic[index]["traffic_id"] = ""
        stats["missing_key"] += 1

    for index in choose_indices(len(traffic), anomaly_rate, 0.50):
        traffic[index]["area_id"] = random.choice(["", "A999"])
        stats["invalid_area_reference"] += 1

    for index in choose_indices(len(traffic), anomaly_rate, 1.2):
        field = random.choice(["vehicle_count", "avg_speed", "congestion_index"])
        if field == "vehicle_count":
            traffic[index][field] = random.choice([-5, -1])
        elif field == "avg_speed":
            traffic[index][field] = random.choice([-10, 180])
        else:
            traffic[index][field] = random.choice([-1, 13])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(traffic), anomaly_rate, 0.40):
        traffic[index][random.choice(["time_slot", "event_type"])] = random.choice(["unknown", ""])
        stats["invalid_enum"] += 1

    return stats


def inject_weather_anomalies(weather: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_key": 0, "invalid_area_reference": 0, "invalid_metric": 0, "invalid_enum": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(weather), anomaly_rate, 0.50):
        weather[index]["weather_id"] = ""
        stats["missing_key"] += 1

    for index in choose_indices(len(weather), anomaly_rate, 0.50):
        weather[index]["area_id"] = random.choice(["", "A999"])
        stats["invalid_area_reference"] += 1

    for index in choose_indices(len(weather), anomaly_rate, 1.2):
        field = random.choice(["temperature_c", "wind_speed_mps", "visibility_km", "rainfall_mm", "weather_risk_level"])
        if field == "temperature_c":
            weather[index][field] = random.choice([-30, 65])
        elif field == "wind_speed_mps":
            weather[index][field] = random.choice([-1, 40])
        elif field == "visibility_km":
            weather[index][field] = random.choice([-1, 99])
        elif field == "rainfall_mm":
            weather[index][field] = random.choice([-1, 300])
        else:
            weather[index][field] = random.choice([0, 6])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(weather), anomaly_rate, 0.40):
        weather[index][random.choice(["time_slot", "weather_type"])] = random.choice(["unknown", ""])
        stats["invalid_enum"] += 1

    return stats


def inject_order_anomalies(orders: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {
        "missing_key": 0,
        "invalid_area_reference": 0,
        "invalid_metric": 0,
        "invalid_enum": 0,
        "inconsistent_uav_flag": 0,
    }
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(orders), anomaly_rate, 0.50):
        orders[index]["order_id"] = ""
        stats["missing_key"] += 1

    for index in choose_indices(len(orders), anomaly_rate, 0.70):
        orders[index][random.choice(["start_area_id", "end_area_id"])] = random.choice(["", "A999"])
        stats["invalid_area_reference"] += 1

    for index in choose_indices(len(orders), anomaly_rate, 1.3):
        field = random.choice(["weight_kg", "priority_level", "ground_distance_km", "ground_estimated_time_min", "uav_estimated_time_min"])
        if field == "priority_level":
            orders[index][field] = random.choice([0, 6])
        else:
            orders[index][field] = random.choice([-1, 0, 999])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(orders), anomaly_rate, 0.60):
        orders[index][random.choice(["time_slot", "goods_type", "order_status"])] = random.choice(["unknown", ""])
        stats["invalid_enum"] += 1

    for index in choose_indices(len(orders), anomaly_rate, 0.80):
        orders[index]["uav_available"] = 1
        orders[index]["route_id"] = ""
        orders[index]["uav_estimated_time_min"] = ""
        stats["inconsistent_uav_flag"] += 1

    return stats


def inject_airspace_control_anomalies(controls: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_key": 0, "invalid_area_reference": 0, "invalid_metric": 0, "invalid_enum": 0, "invalid_time_range": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(controls), anomaly_rate, 0.50):
        controls[index]["control_id"] = ""
        stats["missing_key"] += 1

    for index in choose_indices(len(controls), anomaly_rate, 0.60):
        controls[index]["area_id"] = random.choice(["", "A999"])
        stats["invalid_area_reference"] += 1

    for index in choose_indices(len(controls), anomaly_rate, 0.80):
        controls[index]["impact_level"] = random.choice([0, 6, -1])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(controls), anomaly_rate, 0.60):
        controls[index][random.choice(["control_type", "time_slot"])] = random.choice(["unknown", ""])
        stats["invalid_enum"] += 1

    for index in choose_indices(len(controls), anomaly_rate, 0.40):
        controls[index]["end_time"] = controls[index]["start_time"]
        stats["invalid_time_range"] += 1

    return stats


def inject_flight_record_anomalies(flights: list[dict], anomaly_rate: float) -> dict[str, int]:
    stats = {"missing_key": 0, "invalid_route_reference": 0, "invalid_metric": 0, "invalid_enum": 0, "invalid_time_range": 0}
    if anomaly_rate <= 0:
        return stats

    for index in choose_indices(len(flights), anomaly_rate, 0.50):
        flights[index]["flight_id"] = ""
        stats["missing_key"] += 1

    for index in choose_indices(len(flights), anomaly_rate, 0.50):
        flights[index]["route_id"] = random.choice(["", "R999"])
        stats["invalid_route_reference"] += 1

    for index in choose_indices(len(flights), anomaly_rate, 0.80):
        flights[index][random.choice(["actual_flight_time_min", "payload_kg"])] = random.choice([-1, 0, 999])
        stats["invalid_metric"] += 1

    for index in choose_indices(len(flights), anomaly_rate, 0.40):
        flights[index][random.choice(["time_slot", "flight_status"])] = random.choice(["unknown", ""])
        stats["invalid_enum"] += 1

    for index in choose_indices(len(flights), anomaly_rate, 0.30):
        flights[index]["departure_time"] = ""
        stats["invalid_time_range"] += 1

    return stats


def inject_anomalies(
    areas: list[dict],
    routes: list[dict],
    traffic: list[dict],
    weather: list[dict],
    orders: list[dict],
    controls: list[dict],
    flights: list[dict],
    anomaly_rate: float,
    anomaly_seed: int,
) -> dict[str, dict[str, int]]:
    anomaly_rate = clamp_rate(anomaly_rate)
    if anomaly_rate <= 0:
        return {}

    random.seed(anomaly_seed)
    valid_area_ids = [row["area_id"] for row in areas if row.get("area_id")]
    return {
        "dim_area": inject_area_anomalies(areas, anomaly_rate),
        "uav_route": inject_route_anomalies(routes, valid_area_ids, anomaly_rate),
        "traffic_flow": inject_traffic_anomalies(traffic, anomaly_rate),
        "weather": inject_weather_anomalies(weather, anomaly_rate),
        "delivery_order": inject_order_anomalies(orders, anomaly_rate),
        "airspace_control": inject_airspace_control_anomalies(controls, anomaly_rate),
        "uav_flight_record": inject_flight_record_anomalies(flights, anomaly_rate),
    }


def print_anomaly_summary(summary: dict[str, dict[str, int]]) -> None:
    if not summary:
        print("Anomaly injection disabled.")
        return
    print("Injected controllable anomalies:")
    for table_name, metrics in summary.items():
        total = sum(metrics.values())
        detail = ", ".join(f"{name}={count}" for name, count in metrics.items() if count > 0)
        print(f"- {table_name}: {total} ({detail if detail else 'no effective anomalies'})")


def area_rows(areas: list[Area]) -> list[dict]:
    return [area.__dict__ for area in areas]


def route_rows(routes: list[Route]) -> list[dict]:
    return [route.__dict__ for route in routes]


def airspace_control_rows(controls: list[AirspaceControl]) -> list[dict]:
    return [control.__dict__ for control in controls]


def main() -> None:
    args = parse_args()
    random.seed(args.seed)
    fake = make_faker(args.seed)

    output_dir = Path(args.output_dir).resolve()
    dates = date_range(args.start_date, args.days)

    areas = generate_areas(args.areas)
    routes = generate_routes(areas, args.routes, fake)
    traffic = generate_traffic(areas, dates)
    weather = generate_weather(areas, dates)
    controls = generate_airspace_controls(areas, dates, args.controls_per_day)
    orders = generate_orders(areas, routes, dates, args.orders_per_day, weather)
    flights = generate_flight_records(orders, routes)

    area_output_rows = area_rows(areas)
    route_output_rows = route_rows(routes)
    control_output_rows = airspace_control_rows(controls)
    anomaly_summary = inject_anomalies(
        area_output_rows,
        route_output_rows,
        traffic,
        weather,
        orders,
        control_output_rows,
        flights,
        args.anomaly_rate,
        args.anomaly_seed,
    )

    write_csv(
        output_dir / "dim_area.csv",
        area_output_rows,
        ["area_id", "area_name", "district_name", "area_type", "center_lng", "center_lat", "population_level", "logistics_demand_level"],
    )
    write_csv(
        output_dir / "uav_route.csv",
        route_output_rows,
        ["route_id", "start_area_id", "end_area_id", "start_point_name", "end_point_name", "flight_distance_km", "avg_flight_time_min", "success_rate", "risk_level", "max_payload_kg", "route_status"],
    )
    write_csv(
        output_dir / "traffic_flow.csv",
        traffic,
        ["traffic_id", "area_id", "road_id", "record_time", "time_slot", "vehicle_count", "avg_speed", "congestion_index", "event_type", "dt"],
    )
    write_csv(
        output_dir / "weather.csv",
        weather,
        ["weather_id", "area_id", "record_time", "time_slot", "temperature_c", "wind_speed_mps", "visibility_km", "rainfall_mm", "weather_type", "weather_risk_level", "dt"],
    )
    write_csv(
        output_dir / "airspace_control.csv",
        control_output_rows,
        ["control_id", "area_id", "control_type", "start_time", "end_time", "time_slot", "impact_level", "description", "dt"],
    )
    write_csv(
        output_dir / "delivery_order.csv",
        orders,
        ["order_id", "start_area_id", "end_area_id", "route_id", "order_time", "time_slot", "goods_type", "weight_kg", "priority_level", "ground_distance_km", "ground_estimated_time_min", "uav_estimated_time_min", "uav_available", "order_status", "dt"],
    )
    write_csv(
        output_dir / "uav_flight_record.csv",
        flights,
        ["flight_id", "order_id", "route_id", "departure_time", "arrival_time", "time_slot", "actual_flight_time_min", "payload_kg", "flight_status", "failure_reason", "dt"],
    )

    print(f"Generated Shenzhen scenario data in: {output_dir}")
    print(f"- dim_area.csv: {len(areas)} rows")
    print(f"- uav_route.csv: {len(routes)} rows")
    print(f"- traffic_flow.csv: {len(traffic)} rows")
    print(f"- weather.csv: {len(weather)} rows")
    print(f"- airspace_control.csv: {len(controls)} rows")
    print(f"- delivery_order.csv: {len(orders)} rows")
    print(f"- uav_flight_record.csv: {len(flights)} rows")
    print_anomaly_summary(anomaly_summary)
    if fake is None:
        print("Faker is not installed. Used built-in fallback station names.")


if __name__ == "__main__":
    main()
