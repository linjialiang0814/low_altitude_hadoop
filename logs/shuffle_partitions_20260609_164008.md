# Spark Shuffle Partition Experiment

- Experiment ID: shuffle_partitions_20260609_164008
- Project root: /home/lin/projects/hadoop_project
- Partitions: 4,8,16
- Repeat: 1
- DT: 2026-05-21
- Set default parallelism to shuffle: true
- Result file: /home/lin/projects/hadoop_project/logs/performance/spark-experiments/shuffle_partitions_20260609_164008_results.tsv
- Generated at: 2026-06-09 16:42:41

## Raw Results

| experiment_id | repeat | shuffle_partitions | default_parallelism | run_id | status | started_at | finished_at | duration_seconds | dt | master | deploy_mode | driver_memory | executor_memory | executor_cores | num_executors | adaptive_enabled | log_file |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| shuffle_partitions_20260609_164008 | 1 | 4 | 4 | shuffle_partitions_20260609_164008_shuffle4_rep1 | SUCCESS | 2026-06-09 16:40:08 | 2026-06-09 16:41:01 | 53 | 2026-05-21 | yarn | client | 1g | 1g | 1 | 1 | true | /home/lin/projects/hadoop_project/logs/performance/spark-runs/area_recommendation_shuffle_partitions_20260609_164008_shuffle4_rep1.log |
| shuffle_partitions_20260609_164008 | 1 | 8 | 8 | shuffle_partitions_20260609_164008_shuffle8_rep1 | SUCCESS | 2026-06-09 16:41:01 | 2026-06-09 16:41:51 | 50 | 2026-05-21 | yarn | client | 1g | 1g | 1 | 1 | true | /home/lin/projects/hadoop_project/logs/performance/spark-runs/area_recommendation_shuffle_partitions_20260609_164008_shuffle8_rep1.log |
| shuffle_partitions_20260609_164008 | 1 | 16 | 16 | shuffle_partitions_20260609_164008_shuffle16_rep1 | SUCCESS | 2026-06-09 16:41:51 | 2026-06-09 16:42:41 | 50 | 2026-05-21 | yarn | client | 1g | 1g | 1 | 1 | true | /home/lin/projects/hadoop_project/logs/performance/spark-runs/area_recommendation_shuffle_partitions_20260609_164008_shuffle16_rep1.log |

## Summary By Shuffle Partitions

| shuffle_partitions | successful_runs | avg_duration_seconds | min_duration_seconds | max_duration_seconds |
| --- | --- | --- | --- | --- |
| 4 | 1 | 53.00 | 53 | 53 |
| 8 | 1 | 50.00 | 50 | 50 |
| 16 | 1 | 50.00 | 50 | 50 |

## Interpretation

- Prefer the lowest stable duration, but ignore tiny differences under normal WSL noise.
- For the current small demo dataset, lower shuffle partitions often perform as well as or better than higher values because fewer small tasks are launched.
- If all durations are close, keep the current default `8` for readability and future growth.
