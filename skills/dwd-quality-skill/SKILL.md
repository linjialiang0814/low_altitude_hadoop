---
name: dwd-quality-skill
description: Run DWD and warehouse data quality checks for this Hive-based low-altitude logistics project. Use when an agent needs to inspect missing fields, duplicate keys, invalid references, abnormal coordinates or time values, partition consistency, airspace control quality, UAV flight record quality, or storage format.
---

# DWD Quality Skill

Use this skill to run warehouse quality checks after Hive ODS/DWD/DWS tables have been built.

## Inputs

Read these environment variables when provided:

- `DATABASE`: Hive database name, default `low_altitude_logistics`.
- `DT`: Optional partition date for scripts that support date filtering.
- `CHECK_STORAGE`: Whether to inspect table storage format, default `false`.

## Workflow

1. Run `scripts/run.sh` from this skill.
2. The script runs the main DWD quality report check.
3. The script also runs focused checks for airspace control, UAV flight records, and DWS time-slot outputs when those scripts exist.
4. If `CHECK_STORAGE=true`, inspect Hive table storage formats.

## Notes

- Run `hive-warehouse-skill` before this skill.
- Non-zero high-severity quality counts require investigation unless anomaly data was intentionally injected.
- When testing anomaly injection, compare ODS quality counts with DWD retained row counts.
