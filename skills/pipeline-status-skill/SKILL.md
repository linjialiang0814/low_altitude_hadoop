---
name: pipeline-status-skill
description: Check the health and data availability of the low-altitude logistics data pipeline across HDFS, Hive, Spark ADS, MySQL, and backend APIs. Use when an agent needs to monitor pipeline status, verify whether previous pipeline stages succeeded, or collect evidence for failure diagnosis.
---

# Pipeline Status Skill

Use this skill to inspect the current state of the project data pipeline without rebuilding data.

## Inputs

Read these environment variables when provided:

- `STATUS_CHECKS`: Comma-separated check list, default `hdfs,hive,spark,mysql,backend`.
- `STATUS_STRICT`: Whether any failed check should make the script exit non-zero, default `true`.
- `LOG_DIR`: Status log directory, default `logs/agentic-pipeline-status`.
- `HDFS_ROOT`: HDFS root path, default `/data/low_altitude`.
- `DATABASE`: Hive database name, default `low_altitude_logistics`.
- `DT`: Optional date partition for Spark ADS checks.
- `MYSQL_USER`: MySQL user, default `low_altitude_app`.
- `MYSQL_PASSWORD`: MySQL password, default `low_altitude_app_123`.
- `MYSQL_DATABASE`: MySQL database, default `low_altitude_logistics`.
- `BASE_URL`: Backend API base URL, default `http://localhost:8081`.

## Supported Checks

- `hdfs`: Check ODS paths in HDFS.
- `hive`: Check core ODS, DWD, DWS, and Hive ADS table row counts.
- `spark`: Check Spark ADS tables.
- `mysql`: Check MySQL result tables.
- `backend`: Check backend API endpoints.
- `storage`: Check Hive table storage format.
- `yarn`: Check YARN applications when `yarn` is available.

## Workflow

1. Resolve checks from `STATUS_CHECKS`.
2. Run each check independently.
3. Record each check as `PASS` or `FAIL`.
4. Write per-check logs and a tab-separated summary.
5. Exit non-zero if any check failed and `STATUS_STRICT=true`.

## Notes

- This skill is read-only by design.
- Use it after `pipeline-orchestrator-skill` to verify chain health.
- Set `STATUS_STRICT=false` when collecting diagnostic evidence without stopping a larger workflow.
