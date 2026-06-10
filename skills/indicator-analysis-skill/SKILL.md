---
name: indicator-analysis-skill
description: Analyze ADS indicators for the low-altitude logistics project and generate deterministic explanations for area recommendation, time-slot recommendation, route efficiency, and overall performance. Use when an agent needs to explain why a region, time slot, or UAV route performs well or poorly based on MySQL result tables.
---

# Indicator Analysis Skill

Use this skill to explain metrics from the MySQL ADS result tables.

## Inputs

Read these environment variables when provided:

- `ANALYSIS_TARGET`: Analysis target, default `all`.
- `DT`: Optional date. If empty, use the latest `dt` in `area_recommendation`.
- `AREA_ID`: Optional area id for focused area analysis.
- `ROUTE_ID`: Optional route id for focused route analysis.
- `TIME_SLOT`: Optional time slot for focused time-slot analysis.
- `LIMIT`: Number of ranked rows to include, default `5`.
- `MYSQL_USER`: MySQL user, default `low_altitude_app`.
- `MYSQL_PASSWORD`: MySQL password, default `low_altitude_app_123`.
- `MYSQL_DATABASE`: MySQL database, default `low_altitude_logistics`.
- `LOG_DIR`: Output directory, default `logs/indicator-analysis`.

## Supported Targets

- `all`: Generate overview, area, time-slot, and route explanations.
- `overview`: Analyze overall daily status.
- `area`: Explain area recommendation scores.
- `time-slot`: Explain time-slot recommendation scores.
- `route`: Explain route efficiency scores.

## Workflow

1. Resolve the analysis date.
2. Query MySQL ADS result tables.
3. Build ranked metric tables.
4. Apply deterministic explanation rules.
5. Write a Markdown report.

## Notes

- This skill reads MySQL result tables; run Spark ADS and MySQL sync before using it.
- This skill does not call large Hadoop/Spark jobs.
- Use it after `pipeline-status-skill` when the pipeline is healthy.
