---
name: spark-analysis-skill
description: Run Spark ADS analysis for this low-altitude logistics project. Use when an agent needs to generate area recommendations, time-slot recommendations, delivery mode comparison, route efficiency ranking, route feature scoring, or overall area recommendation tables from Hive DWS data.
---

# Spark Analysis Skill

Use this skill to run the Spark main analysis job and validate Spark ADS results.

## Inputs

Read these environment variables when provided:

- `DATABASE`: Hive database name, default `low_altitude_logistics`.
- `DT`: Optional partition date. Empty means full analysis across all dates.
- `SPARK_MASTER`: Spark master, default `yarn`.
- `SPARK_DEPLOY_MODE`: Spark deploy mode, default `client`.
- `CHECK_RESULTS`: Whether to run Spark ADS result checks, default `true`.

## Workflow

1. Run `scripts/run.sh` from this skill.
2. The script checks Spark/Hive prerequisites when the prerequisite script exists.
3. The script calls `scripts/spark/run_area_recommendation.sh`.
4. The script checks Spark ADS result tables by default.

## Notes

- Run `hive-warehouse-skill` before this skill.
- Run without `DT` when full-refreshing Spark ADS table format or overall results.
- Run with `DT=yyyy-MM-dd` for partition-level analysis.
