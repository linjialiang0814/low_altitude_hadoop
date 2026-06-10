#!/usr/bin/env python3
"""Generate deterministic indicator analysis reports from MySQL ADS tables."""

from __future__ import annotations

import csv
import os
import subprocess
import sys
from datetime import datetime
from pathlib import Path
from typing import Iterable


def env(name: str, default: str) -> str:
    return os.environ.get(name, default).strip()


MYSQL_USER = env("MYSQL_USER", "low_altitude_app")
MYSQL_PASSWORD = env("MYSQL_PASSWORD", "low_altitude_app_123")
MYSQL_DATABASE = env("MYSQL_DATABASE", "low_altitude_logistics")
ANALYSIS_TARGET = env("ANALYSIS_TARGET", "all").lower()
DT = env("DT", "")
AREA_ID = env("AREA_ID", "")
ROUTE_ID = env("ROUTE_ID", "")
TIME_SLOT = env("TIME_SLOT", "")
LIMIT = int(env("LIMIT", "5") or "5")
PROJECT_ROOT = Path(__file__).resolve().parents[3]
LOG_DIR = Path(env("LOG_DIR", str(PROJECT_ROOT / "logs" / "indicator-analysis")))
RUN_ID = env("RUN_ID", datetime.now().strftime("%Y%m%d_%H%M%S"))


def mysql_query(sql: str) -> list[dict[str, str]]:
    command = [
        "mysql",
        f"-u{MYSQL_USER}",
        f"-p{MYSQL_PASSWORD}",
        "--batch",
        "--raw",
        MYSQL_DATABASE,
        "-e",
        sql,
    ]
    result = subprocess.run(command, check=True, capture_output=True, text=True)
    if not result.stdout.strip():
        return []
    reader = csv.DictReader(result.stdout.splitlines(), delimiter="\t")
    return [dict(row) for row in reader]


def mysql_scalar(sql: str) -> str:
    rows = mysql_query(sql)
    if not rows:
        return ""
    return next(iter(rows[0].values()), "")


def sql_string(value: str) -> str:
    return "'" + value.replace("\\", "\\\\").replace("'", "''") + "'"


def md_table(rows: list[dict[str, str]], columns: Iterable[str]) -> str:
    columns = list(columns)
    if not rows:
        return "_No data returned._\n"
    lines = [
        "| " + " | ".join(columns) + " |",
        "| " + " | ".join(["---"] * len(columns)) + " |",
    ]
    for row in rows:
        lines.append("| " + " | ".join(str(row.get(column, "")) for column in columns) + " |")
    return "\n".join(lines) + "\n"


def fnum(row: dict[str, str], key: str) -> float:
    try:
        return float(row.get(key, "0") or 0)
    except ValueError:
        return 0.0


def level_for_score(score: float) -> str:
    if score >= 80:
        return "A"
    if score >= 60:
        return "B"
    if score >= 40:
        return "C"
    return "D"


def explain_area(row: dict[str, str]) -> list[str]:
    score = fnum(row, "area_recommend_score")
    messages = [
        f"{row.get('area_name', row.get('area_id', '-'))} 综合推荐分为 {score:.2f}，等级 {row.get('recommend_level', level_for_score(score))}。"
    ]
    if fnum(row, "traffic_pressure_score") >= 75:
        messages.append("地面交通压力较高，低空物流替代价值明显。")
    elif fnum(row, "traffic_pressure_score") < 45:
        messages.append("地面交通压力不高，低空替代紧迫性相对有限。")

    if fnum(row, "uav_efficiency_score") >= 75:
        messages.append("无人机节省时间能力较强，是推荐分的重要正向来源。")
    elif fnum(row, "uav_efficiency_score") < 45:
        messages.append("无人机节省时间优势不足，会压低区域推荐分。")

    if fnum(row, "route_stability_score") < 60:
        messages.append("航线稳定性偏弱，建议优先排查飞行成功率、风险等级和真实飞行记录覆盖情况。")
    if fnum(row, "airspace_safety_score") < 70:
        messages.append("空域安全分偏低，可能受到限飞、禁飞或临时管制影响。")
    if fnum(row, "weather_safety_score") < 70:
        messages.append("天气安全分偏低，天气风险对低空配送可用性有影响。")
    if len(messages) == 1:
        messages.append("各项子指标较均衡，当前推荐分主要来自多因素综合表现。")
    return messages


def explain_time_slot(row: dict[str, str]) -> list[str]:
    score = fnum(row, "time_slot_recommend_score")
    messages = [
        f"{row.get('dt', '-')} {row.get('time_slot', '-')} 的 {row.get('area_name', '-')} 时段推荐分为 {score:.2f}。"
    ]
    if fnum(row, "order_count") >= 80:
        messages.append("该时段订单量较高，具备集中调度价值。")
    if fnum(row, "traffic_pressure_score") >= 75:
        messages.append("拥堵压力较高，低空配送可缓解地面交通压力。")
    if fnum(row, "airspace_control_pressure_score") >= 50:
        messages.append("空域管制压力较高，需要结合管制窗口谨慎调度。")
    if fnum(row, "uav_efficiency_score") < 50:
        messages.append("无人机时效优势不足，不宜仅凭订单量提升优先级。")
    if len(messages) == 1:
        messages.append("该时段暂无特别突出的单一驱动因素，建议结合区域总体趋势观察。")
    return messages


def explain_route(row: dict[str, str]) -> list[str]:
    score = fnum(row, "route_recommend_score")
    messages = [
        f"航线 {row.get('route_id', '-')} 推荐分为 {score:.2f}，等级 {row.get('route_recommend_level', level_for_score(score))}。"
    ]
    if fnum(row, "success_score") >= 80:
        messages.append("飞行成功率表现较好，是航线评分的核心支撑。")
    else:
        messages.append("飞行成功率仍有优化空间。")
    if fnum(row, "risk_safety_score") < 60:
        messages.append("风险安全分偏低，建议关注航线风险等级和空域约束。")
    if fnum(row, "time_efficiency_score") >= 75:
        messages.append("单位距离飞行耗时表现较好，时效优势明显。")
    if fnum(row, "flight_activity_score") < 40:
        messages.append("真实飞行记录覆盖不足，当前评分的数据置信度可能偏弱。")
    if row.get("metric_source") == "flight_record":
        messages.append("该航线已使用真实飞行记录作为核心指标来源。")
    return messages


def section(title: str) -> list[str]:
    return ["", f"## {title}", ""]


def build_overview(target_dt: str) -> list[str]:
    rows = mysql_query(
        f"""
        SELECT
          dt,
          COUNT(*) AS area_count,
          SUM(order_count) AS total_order_count,
          ROUND(AVG(area_recommend_score), 2) AS avg_area_score,
          ROUND(AVG(avg_saved_time_min), 2) AS avg_saved_time_min,
          ROUND(AVG(avg_congestion_index), 2) AS avg_congestion_index,
          ROUND(AVG(airspace_safety_score), 2) AS avg_airspace_safety_score
        FROM area_recommendation
        WHERE dt = {sql_string(target_dt)}
        GROUP BY dt;
        """
    )
    lines = section("Overview")
    lines.append(md_table(rows, ["dt", "area_count", "total_order_count", "avg_area_score", "avg_saved_time_min", "avg_congestion_index", "avg_airspace_safety_score"]))
    if rows:
        row = rows[0]
        lines.append(
            f"- {target_dt} 共覆盖 {row.get('area_count')} 个区域，总订单量 {row.get('total_order_count')}，平均区域推荐分 {row.get('avg_area_score')}。"
        )
    return lines


def build_area_analysis(target_dt: str) -> list[str]:
    where = f"dt = {sql_string(target_dt)}"
    if AREA_ID:
        where += f" AND area_id = {sql_string(AREA_ID)}"
    rows = mysql_query(
        f"""
        SELECT
          dt, area_id, area_name, order_count,
          ROUND(traffic_pressure_score, 2) AS traffic_pressure_score,
          ROUND(uav_efficiency_score, 2) AS uav_efficiency_score,
          ROUND(weather_safety_score, 2) AS weather_safety_score,
          ROUND(route_stability_score, 2) AS route_stability_score,
          ROUND(airspace_safety_score, 2) AS airspace_safety_score,
          ROUND(area_recommend_score, 2) AS area_recommend_score,
          recommend_level
        FROM area_recommendation
        WHERE {where}
        ORDER BY area_recommend_score DESC
        LIMIT {LIMIT};
        """
    )
    lines = section("Area Recommendation Analysis")
    lines.append(md_table(rows, ["dt", "area_id", "area_name", "order_count", "traffic_pressure_score", "uav_efficiency_score", "weather_safety_score", "route_stability_score", "airspace_safety_score", "area_recommend_score", "recommend_level"]))
    for row in rows:
        lines.extend("- " + message for message in explain_area(row))
    return lines


def build_time_slot_analysis(target_dt: str) -> list[str]:
    where = f"dt = {sql_string(target_dt)}"
    if AREA_ID:
        where += f" AND area_id = {sql_string(AREA_ID)}"
    if TIME_SLOT:
        where += f" AND time_slot = {sql_string(TIME_SLOT)}"
    rows = mysql_query(
        f"""
        SELECT
          dt, time_slot, area_id, area_name, order_count,
          ROUND(traffic_pressure_score, 2) AS traffic_pressure_score,
          ROUND(uav_efficiency_score, 2) AS uav_efficiency_score,
          ROUND(airspace_control_pressure_score, 2) AS airspace_control_pressure_score,
          ROUND(airspace_safety_score, 2) AS airspace_safety_score,
          ROUND(time_slot_recommend_score, 2) AS time_slot_recommend_score,
          time_slot_recommend_level
        FROM area_time_slot_recommendation
        WHERE {where}
        ORDER BY time_slot_recommend_score DESC
        LIMIT {LIMIT};
        """
    )
    lines = section("Time-Slot Analysis")
    lines.append(md_table(rows, ["dt", "time_slot", "area_id", "area_name", "order_count", "traffic_pressure_score", "uav_efficiency_score", "airspace_control_pressure_score", "airspace_safety_score", "time_slot_recommend_score", "time_slot_recommend_level"]))
    for row in rows:
        lines.extend("- " + message for message in explain_time_slot(row))
    return lines


def build_route_analysis(target_dt: str) -> list[str]:
    where = f"dt = {sql_string(target_dt)}"
    if ROUTE_ID:
        where += f" AND route_id = {sql_string(ROUTE_ID)}"
    rows = mysql_query(
        f"""
        SELECT
          dt, route_id, start_area_name, end_area_name,
          flight_count, metric_source,
          ROUND(success_score, 2) AS success_score,
          ROUND(risk_safety_score, 2) AS risk_safety_score,
          ROUND(time_efficiency_score, 2) AS time_efficiency_score,
          ROUND(flight_activity_score, 2) AS flight_activity_score,
          ROUND(data_confidence_score, 2) AS data_confidence_score,
          ROUND(route_recommend_score, 2) AS route_recommend_score,
          route_recommend_level
        FROM route_efficiency_rank
        WHERE {where}
        ORDER BY route_recommend_score DESC, flight_count DESC
        LIMIT {LIMIT};
        """
    )
    lines = section("Route Efficiency Analysis")
    lines.append(md_table(rows, ["dt", "route_id", "start_area_name", "end_area_name", "flight_count", "metric_source", "success_score", "risk_safety_score", "time_efficiency_score", "flight_activity_score", "data_confidence_score", "route_recommend_score", "route_recommend_level"]))
    for row in rows:
        lines.extend("- " + message for message in explain_route(row))
    return lines


def main() -> int:
    if ANALYSIS_TARGET not in {"all", "overview", "area", "time-slot", "route"}:
        print(f"Unsupported ANALYSIS_TARGET: {ANALYSIS_TARGET}", file=sys.stderr)
        return 1

    target_dt = DT or mysql_scalar("SELECT COALESCE(MAX(dt), '') AS dt FROM area_recommendation;")
    if not target_dt:
        print("No dt found in area_recommendation.", file=sys.stderr)
        return 1

    LOG_DIR.mkdir(parents=True, exist_ok=True)
    report_file = LOG_DIR / f"indicator_analysis_{RUN_ID}.md"

    lines = [
        "# Indicator Analysis Report",
        "",
        f"- Run ID: {RUN_ID}",
        f"- Target: {ANALYSIS_TARGET}",
        f"- Date: {target_dt}",
        f"- Area ID: {AREA_ID or 'ALL'}",
        f"- Route ID: {ROUTE_ID or 'ALL'}",
        f"- Time Slot: {TIME_SLOT or 'ALL'}",
        f"- Limit: {LIMIT}",
    ]

    if ANALYSIS_TARGET in {"all", "overview"}:
        lines.extend(build_overview(target_dt))
    if ANALYSIS_TARGET in {"all", "area"}:
        lines.extend(build_area_analysis(target_dt))
    if ANALYSIS_TARGET in {"all", "time-slot"}:
        lines.extend(build_time_slot_analysis(target_dt))
    if ANALYSIS_TARGET in {"all", "route"}:
        lines.extend(build_route_analysis(target_dt))

    report_file.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[indicator-analysis-skill] report generated: {report_file}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
