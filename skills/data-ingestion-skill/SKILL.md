---
name: data-ingestion-skill
description: Upload generated raw CSV data into HDFS ODS paths for this Hadoop low-altitude logistics project. Use when an agent needs to initialize HDFS directories, upload dimension and fact tables, split fact tables by dt partition, and list ODS data.
---

# Data Ingestion Skill

Use this skill to upload local raw CSV files into HDFS ODS paths.

## Inputs

Read these environment variables when provided:

- `LOCAL_RAW_DIR`: Local raw CSV directory, default `data-samples/raw`.
- `HDFS_ROOT`: HDFS root path, default `/data/low_altitude`.

## Workflow

1. Run `scripts/run.sh` from this skill.
2. The script initializes required HDFS directories.
3. The script uploads raw CSV files to ODS.
4. Fact tables are split by `dt` partition during upload.
5. The script lists ODS data after upload.

## Expected ODS Tables

- `dim_area`
- `uav_route`
- `traffic_flow`
- `delivery_order`
- `weather`
- `airspace_control`
- `uav_flight_record`

## Notes

- Run `data-generation-skill` before this skill unless raw CSV files already exist.
- If upload fails with missing `dt`, inspect the local CSV header first.
