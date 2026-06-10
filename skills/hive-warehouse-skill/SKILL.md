---
name: hive-warehouse-skill
description: Build the Hive warehouse layers for this Hadoop low-altitude logistics project. Use when an agent needs to create the Hive database, create ODS/DWD/DWS/ADS tables, repair ODS partitions, load DWD/DWS/ADS data, generate DWD quality reports, and check Hive results.
---

# Hive Warehouse Skill

Use this skill to run the Hive warehouse pipeline.

## Inputs

Read these environment variables when provided:

- `DATABASE`: Hive database name, default defined by the SQL scripts.

## Workflow

1. Run `scripts/run.sh` from this skill.
2. The script calls `scripts/hive/run_all_hive.sh`.
3. The Hive pipeline creates or refreshes ODS, DWD, DWS, and Hive ADS tables.
4. The pipeline also generates quality report and summary tables.

## Important Behavior

The current Hive SQL scripts use `DROP TABLE IF EXISTS` for many managed tables. Treat this skill as a rebuild operation for the warehouse layers.

## Notes

- Run `data-ingestion-skill` before this skill.
- Run `dwd-quality-skill` after this skill to inspect quality results.
- DWD, DWS, and Hive ADS tables currently use Parquet storage.
