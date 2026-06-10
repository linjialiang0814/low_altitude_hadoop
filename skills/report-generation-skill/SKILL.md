---
name: report-generation-skill
description: Generate a consolidated Markdown report for the Agentic Data Pipeline by summarizing pipeline execution, status checks, indicator analysis, MySQL ADS overview, and the Step10 Skill system. Use when an agent needs a final run report, quality report, or project summary after the pipeline has been executed and checked.
---

# Report Generation Skill

Use this skill to generate a consolidated report for the project pipeline and Step10 Skill system.

## Inputs

Read these environment variables when provided:

- `REPORT_TITLE`: Report title, default `Agentic Data Pipeline Report`.
- `REPORT_DIR`: Output directory, default `logs/report-generation`.
- `RUN_ID`: Optional run id, default current timestamp.
- `REPORT_TYPE`: Report type, default `full`.
- `RUN_STATUS`: Whether to run `pipeline-status-skill` before report generation, default `false`.
- `RUN_INDICATOR`: Whether to run `indicator-analysis-skill` before report generation, default `false`.
- `STATUS_SUMMARY_FILE`: Explicit status summary TSV path.
- `INDICATOR_REPORT_FILE`: Explicit indicator analysis Markdown path.
- `MYSQL_USER`: MySQL user, default `low_altitude_app`.
- `MYSQL_PASSWORD`: MySQL password, default `low_altitude_app_123`.
- `MYSQL_DATABASE`: MySQL database, default `low_altitude_logistics`.

## Workflow

1. Optionally run status and indicator analysis skills.
2. Locate the latest pipeline, status, and indicator report files.
3. Query MySQL ADS overview when MySQL is available.
4. Generate a consolidated Markdown report.

## Output

The output file is:

```text
logs/report-generation/report_<RUN_ID>.md
```

## Notes

- This skill does not rebuild data.
- It is intended as the Step10 closing report generator.
- Use it after `pipeline-orchestrator-skill`, `pipeline-status-skill`, and `indicator-analysis-skill`.
