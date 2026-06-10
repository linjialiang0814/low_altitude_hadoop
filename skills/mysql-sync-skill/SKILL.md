---
name: mysql-sync-skill
description: Synchronize Spark ADS analysis tables into MySQL result tables for the low-altitude logistics project. Use when an agent needs to refresh MySQL data after Spark analysis before backend APIs, status checks, indicator analysis, or report generation.
---

# MySQL Sync Skill

Use this skill to synchronize Spark ADS tables into MySQL.

## Inputs

Read these environment variables when provided:

- `INIT_MYSQL`: Whether to initialize MySQL database and result tables before sync, default `false`.
- `CHECK_MYSQL`: Whether to check MySQL result tables after sync, default `true`.
- `DATABASE`: Hive database name, default `low_altitude_logistics`.
- `MYSQL_URL`: JDBC URL used by the Spark sync job.
- `MYSQL_USER`: MySQL user, default `low_altitude_app`.
- `MYSQL_PASSWORD`: MySQL password, default `low_altitude_app_123`.
- `SPARK_MASTER`: Spark master, default `yarn`.
- `SPARK_DEPLOY_MODE`: Spark deploy mode, default `client`.

## Workflow

1. Optionally initialize MySQL result tables when `INIT_MYSQL=true`.
2. Run `scripts/spark/sync_ads_to_mysql.sh`.
3. Optionally run `scripts/mysql/check_result_tables.sh`.

## Notes

- Run `spark-analysis-skill` before this skill.
- Use `INIT_MYSQL=true` only when rebuilding MySQL result tables.
- This skill depends on the MySQL JDBC jar under `$HIVE_HOME/lib`, matching the existing Spark sync script.
