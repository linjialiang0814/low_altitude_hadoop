#!/usr/bin/env python3
"""Generate a consolidated Agentic Data Pipeline Markdown report."""

from __future__ import annotations

import csv
import os
import subprocess
import sys
from datetime import datetime
from pathlib import Path
from typing import Iterable


PROJECT_ROOT = Path(__file__).resolve().parents[3]


def env(name: str, default: str) -> str:
    return os.environ.get(name, default).strip()


RUN_ID = env("RUN_ID", datetime.now().strftime("%Y%m%d_%H%M%S"))
REPORT_TITLE = env("REPORT_TITLE", "Agentic Data Pipeline Report")
REPORT_TYPE = env("REPORT_TYPE", "full")
REPORT_DIR = Path(env("REPORT_DIR", str(PROJECT_ROOT / "logs" / "report-generation")))
RUN_STATUS = env("RUN_STATUS", "false").lower() in {"1", "true", "yes"}
RUN_INDICATOR = env("RUN_INDICATOR", "false").lower() in {"1", "true", "yes"}
STATUS_SUMMARY_FILE = env("STATUS_SUMMARY_FILE", "")
INDICATOR_REPORT_FILE = env("INDICATOR_REPORT_FILE", "")
MYSQL_USER = env("MYSQL_USER", "low_altitude_app")
MYSQL_PASSWORD = env("MYSQL_PASSWORD", "low_altitude_app_123")
MYSQL_DATABASE = env("MYSQL_DATABASE", "low_altitude_logistics")


def run_optional_skill(script_path: Path, extra_env: dict[str, str] | None = None) -> tuple[bool, str]:
    if not script_path.exists():
        return False, f"Script not found: {script_path}"
    child_env = os.environ.copy()
    if extra_env:
        child_env.update(extra_env)
    result = subprocess.run(["bash", str(script_path)], cwd=PROJECT_ROOT, env=child_env, text=True, capture_output=True)
    output = (result.stdout or "") + (result.stderr or "")
    return result.returncode == 0, output.strip()


def latest_file(pattern: str) -> Path | None:
    matches = sorted(PROJECT_ROOT.glob(pattern), key=lambda path: path.stat().st_mtime, reverse=True)
    return matches[0] if matches else None


def read_text_if_exists(path: Path | None, max_chars: int | None = None) -> str:
    if path is None or not path.exists():
        return ""
    text = path.read_text(encoding="utf-8", errors="replace")
    if max_chars is not None and len(text) > max_chars:
        return text[:max_chars] + "\n\n... truncated ..."
    return text


def read_tsv(path: Path | None) -> list[dict[str, str]]:
    if path is None or not path.exists():
        return []
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines:
        return []
    return [dict(row) for row in csv.DictReader(lines, delimiter="\t")]


def md_table(rows: list[dict[str, str]], columns: Iterable[str] | None = None) -> str:
    if not rows:
        return "_No data available._\n"
    if columns is None:
        columns = list(rows[0].keys())
    columns = list(columns)
    lines = [
        "| " + " | ".join(columns) + " |",
        "| " + " | ".join(["---"] * len(columns)) + " |",
    ]
    for row in rows:
        lines.append("| " + " | ".join(str(row.get(column, "")) for column in columns) + " |")
    return "\n".join(lines) + "\n"


def mysql_query(sql: str) -> tuple[bool, list[dict[str, str]] | str]:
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
    try:
        result = subprocess.run(command, check=True, text=True, capture_output=True)
    except FileNotFoundError:
        return False, "mysql command not found"
    except subprocess.CalledProcessError as exc:
        return False, (exc.stderr or exc.stdout or str(exc)).strip()
    if not result.stdout.strip():
        return True, []
    reader = csv.DictReader(result.stdout.splitlines(), delimiter="\t")
    return True, [dict(row) for row in reader]


def mysql_overview_section() -> list[str]:
    lines = ["", "## MySQL ADS Overview", ""]
    ok, result = mysql_query(
        """
        SELECT 'area_recommendation' AS table_name, COUNT(*) AS row_count FROM area_recommendation
        UNION ALL
        SELECT 'area_overall_recommendation', COUNT(*) FROM area_overall_recommendation
        UNION ALL
        SELECT 'area_time_slot_recommendation', COUNT(*) FROM area_time_slot_recommendation
        UNION ALL
        SELECT 'route_efficiency_rank', COUNT(*) FROM route_efficiency_rank
        UNION ALL
        SELECT 'delivery_mode_compare', COUNT(*) FROM delivery_mode_compare
        UNION ALL
        SELECT 'map_area_node', COUNT(*) FROM map_area_node
        UNION ALL
        SELECT 'map_route_edge', COUNT(*) FROM map_route_edge;
        """
    )
    if not ok:
        lines.append(f"- MySQL overview unavailable: {result}")
        return lines
    assert isinstance(result, list)
    lines.append(md_table(result, ["table_name", "row_count"]))

    ok, latest = mysql_query(
        """
        SELECT
          COALESCE(MAX(dt), '') AS latest_dt,
          COUNT(DISTINCT dt) AS dt_count,
          ROUND(AVG(area_recommend_score), 2) AS avg_area_score,
          SUM(order_count) AS total_order_count
        FROM area_recommendation;
        """
    )
    if ok and isinstance(latest, list):
        lines.append(md_table(latest, ["latest_dt", "dt_count", "avg_area_score", "total_order_count"]))
    return lines


def skill_system_section() -> list[str]:
    rows = [
        {"skill": "data-generation-skill", "type": "execution", "status": "done", "role": "Generate Shenzhen low-altitude logistics CSV data"},
        {"skill": "data-ingestion-skill", "type": "execution", "status": "done", "role": "Upload raw CSV data into HDFS ODS"},
        {"skill": "hive-warehouse-skill", "type": "execution", "status": "done", "role": "Build ODS/DWD/DWS/ADS Hive warehouse"},
        {"skill": "dwd-quality-skill", "type": "governance", "status": "done", "role": "Check DWD quality and related warehouse outputs"},
        {"skill": "spark-analysis-skill", "type": "execution", "status": "done", "role": "Generate Spark ADS recommendations and scores"},
        {"skill": "mysql-sync-skill", "type": "execution", "status": "done", "role": "Synchronize Spark ADS outputs into MySQL result tables"},
        {"skill": "pipeline-orchestrator-skill", "type": "orchestration", "status": "done", "role": "Run multiple Skills in data-flow order"},
        {"skill": "pipeline-status-skill", "type": "monitoring", "status": "done", "role": "Check HDFS, Hive, Spark, MySQL, and backend status"},
        {"skill": "indicator-analysis-skill", "type": "analysis", "status": "done", "role": "Explain ADS indicators with deterministic rules"},
        {"skill": "report-generation-skill", "type": "output", "status": "done", "role": "Generate consolidated Markdown reports"},
    ]
    return ["", "## Step10 Skill System", "", md_table(rows, ["skill", "type", "status", "role"])]


def summary_observations(status_rows: list[dict[str, str]]) -> list[str]:
    lines = ["", "## Summary Observations", ""]
    if not status_rows:
        lines.append("- No pipeline status summary was found. Run `pipeline-status-skill` for stronger evidence.")
    else:
        failed = [row for row in status_rows if row.get("status") != "PASS"]
        if failed:
            names = ", ".join(row.get("check", "-") for row in failed)
            lines.append(f"- Status checks contain failures: {names}. Review the corresponding check logs.")
        else:
            lines.append("- All recorded status checks passed.")
    lines.append("- The report is generated from existing pipeline logs and MySQL ADS tables; it does not rebuild data.")
    lines.append("- Step10 now covers execution, orchestration, monitoring, analysis, and report generation Skills.")
    return lines


def main() -> int:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)

    optional_runs: list[str] = []
    if RUN_STATUS:
        ok, output = run_optional_skill(
            PROJECT_ROOT / "skills" / "pipeline-status-skill" / "scripts" / "run.sh",
            {"STATUS_STRICT": "false"},
        )
        optional_runs.append(f"pipeline-status-skill: {'PASS' if ok else 'FAIL'}\n\n```text\n{output[-3000:]}\n```")
    if RUN_INDICATOR:
        ok, output = run_optional_skill(PROJECT_ROOT / "skills" / "indicator-analysis-skill" / "scripts" / "run.sh")
        optional_runs.append(f"indicator-analysis-skill: {'PASS' if ok else 'FAIL'}\n\n```text\n{output[-3000:]}\n```")

    pipeline_summary = latest_file("logs/agentic-pipeline/pipeline_*_summary.tsv")
    status_summary = Path(STATUS_SUMMARY_FILE) if STATUS_SUMMARY_FILE else latest_file("logs/agentic-pipeline-status/status_*_summary.tsv")
    status_report = latest_file("logs/agentic-pipeline-status/status_*_report.md")
    indicator_report = Path(INDICATOR_REPORT_FILE) if INDICATOR_REPORT_FILE else latest_file("logs/indicator-analysis/indicator_analysis_*.md")

    pipeline_rows = read_tsv(pipeline_summary)
    status_rows = read_tsv(status_summary)

    lines = [
        f"# {REPORT_TITLE}",
        "",
        f"- Run ID: {RUN_ID}",
        f"- Report type: {REPORT_TYPE}",
        f"- Generated at: {datetime.now().strftime('%F %T')}",
        f"- Project root: {PROJECT_ROOT}",
    ]

    if optional_runs:
        lines.extend(["", "## Optional Skill Runs", ""])
        lines.extend(optional_runs)

    lines.extend(skill_system_section())
    lines.extend(summary_observations(status_rows))

    lines.extend(["", "## Pipeline Execution Summary", ""])
    lines.append(f"- Source file: {pipeline_summary if pipeline_summary else 'not found'}")
    lines.append(md_table(pipeline_rows, ["stage", "status", "duration_seconds", "script"]))

    lines.extend(["", "## Pipeline Status Summary", ""])
    lines.append(f"- Source file: {status_summary if status_summary else 'not found'}")
    lines.append(md_table(status_rows, ["check", "status", "duration_seconds", "log_file"]))

    lines.extend(mysql_overview_section())

    lines.extend(["", "## Indicator Analysis Excerpt", ""])
    lines.append(f"- Source file: {indicator_report if indicator_report else 'not found'}")
    indicator_text = read_text_if_exists(indicator_report, max_chars=6000)
    if indicator_text:
        lines.append(indicator_text)
    else:
        lines.append("_No indicator analysis report was found._")

    lines.extend(["", "## Status Report Reference", ""])
    lines.append(f"- Source file: {status_report if status_report else 'not found'}")

    lines.extend(["", "## Recommended Next Steps", ""])
    lines.append("- Add `failure-diagnosis-skill` to interpret failed status logs and provide repair suggestions.")
    lines.append("- Add `agent-query-skill` if natural language question-to-SQL capability is needed.")

    report_file = REPORT_DIR / f"report_{RUN_ID}.md"
    report_file.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[report-generation-skill] report generated: {report_file}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
