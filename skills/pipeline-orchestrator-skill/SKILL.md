---
name: pipeline-orchestrator-skill
description: Orchestrate the project Skill-based data pipeline by calling data generation, HDFS ingestion, Hive warehouse build, DWD quality checks, and Spark analysis skills in a controlled order. Use when an agent needs to run a full or partial Agentic Data Pipeline workflow.
---

# Pipeline Orchestrator Skill

Use this skill to run multiple project Skills in the correct data-flow order.

## Inputs

Read these environment variables when provided:

- `PIPELINE_MODE`: Predefined orchestration mode, default `full`.
- `PIPELINE_STAGES`: Optional comma-separated stage list. When set, it overrides `PIPELINE_MODE`.
- `LOG_DIR`: Pipeline log directory, default `logs/agentic-pipeline`.

The orchestrator passes existing environment variables through to child Skills, including:

- `START_DATE`, `DAYS`, `ANOMALY_RATE`, `OUTPUT_DIR`
- `LOCAL_RAW_DIR`, `HDFS_ROOT`
- `DATABASE`, `DT`, `CHECK_STORAGE`, `CHECK_RESULTS`
- `SPARK_MASTER`, `SPARK_DEPLOY_MODE`

## Modes

- `full`: Run `generation,ingestion,hive,quality,spark,mysql-sync`.
- `refresh-existing-data`: Run `ingestion,hive,quality,spark,mysql-sync`.
- `hive-to-spark`: Run `hive,quality,spark,mysql-sync`.
- `quality-only`: Run `quality`.
- `spark-only`: Run `spark`.
- `hive-only`: Run `hive`.

## Custom Stages

Set `PIPELINE_STAGES` when a precise workflow is needed:

```bash
PIPELINE_STAGES=hive,quality,spark ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

Supported stage names:

- `generation`
- `ingestion`
- `hive`
- `quality`
- `spark`
- `mysql-sync`

## Workflow

1. Determine the stage list from `PIPELINE_STAGES` or `PIPELINE_MODE`.
2. Run each child Skill through its `scripts/run.sh`.
3. Write a pipeline log and a tab-separated summary file.
4. Stop immediately when a stage fails.

## Notes

- Use `full` for a clean end-to-end refresh.
- Use `refresh-existing-data` when local raw CSV already exists.
- Use `hive-to-spark` after HDFS ODS data has already been uploaded.
- Use `DT=yyyy-MM-dd PIPELINE_STAGES=spark` for partition-level Spark refresh.
