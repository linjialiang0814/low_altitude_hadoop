---
name: data-generation-skill
description: Generate and validate Shenzhen low-altitude logistics simulation data for this Hadoop project. Use when an agent needs to create raw CSV files for areas, routes, traffic flow, delivery orders, weather, airspace controls, and UAV flight records, with optional anomaly injection.
---

# Data Generation Skill

Use this skill to generate local raw CSV data for the Shenzhen smart traffic and low-altitude logistics scenario.

## Inputs

Read these environment variables when provided:

- `START_DATE`: Start date, default `2026-05-20`.
- `DAYS`: Number of days, default `1`.
- `AREAS`: Number of Shenzhen areas, default `12`.
- `ROUTES`: Number of UAV routes, default `30`.
- `ORDERS_PER_DAY`: Delivery orders per day, default `1000`.
- `CONTROLS_PER_DAY`: Airspace control records per day, default `18`.
- `SEED`: Main random seed, default `20260520`.
- `ANOMALY_RATE`: Injected dirty-data ratio, default `0.0`.
- `ANOMALY_SEED`: Anomaly random seed, default `20260521`.
- `OUTPUT_DIR`: Output directory, default `data-samples/raw`.
- `ALLOW_ANOMALIES`: Whether validation should allow injected anomalies, default inferred from `ANOMALY_RATE`.

## Workflow

1. Run `scripts/run.sh` from this skill.
2. The script calls `data-generator/generate_all.py`.
3. The script calls `data-generator/validate_generated_data.py`.
4. Treat a zero exit code as success.

## Notes

- Use clean data for normal MVP or demo runs.
- Use `ANOMALY_RATE=0.02` or similar values when testing DWD quality checks.
- Keep generated files under `data-samples/raw` unless the user explicitly asks for another location.
