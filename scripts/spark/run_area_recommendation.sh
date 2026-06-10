#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
JOB_FILE="${PROJECT_ROOT}/spark-jobs/area_recommendation_job.py"
METRICS_HELPER="${PROJECT_ROOT}/scripts/spark/spark_run_metrics.sh"
DATABASE="${DATABASE:-low_altitude_logistics}"
DT="${DT:-}"
MASTER="${SPARK_MASTER:-yarn}"
DEPLOY_MODE="${SPARK_DEPLOY_MODE:-client}"
DRIVER_MEMORY="${SPARK_DRIVER_MEMORY:-1g}"
EXECUTOR_MEMORY="${SPARK_EXECUTOR_MEMORY:-1g}"
EXECUTOR_CORES="${SPARK_EXECUTOR_CORES:-1}"
NUM_EXECUTORS="${SPARK_NUM_EXECUTORS:-1}"
SHUFFLE_PARTITIONS="${SPARK_SQL_SHUFFLE_PARTITIONS:-8}"
DEFAULT_PARALLELISM="${SPARK_DEFAULT_PARALLELISM:-8}"
ADAPTIVE_ENABLED="${SPARK_ADAPTIVE_ENABLED:-true}"

SPARK_ARGS=(
  --master "${MASTER}"
  --deploy-mode "${DEPLOY_MODE}"
  --driver-memory "${DRIVER_MEMORY}"
  --executor-memory "${EXECUTOR_MEMORY}"
  --executor-cores "${EXECUTOR_CORES}"
  --num-executors "${NUM_EXECUTORS}"
  --conf spark.sql.warehouse.dir=/user/hive/warehouse
  --conf spark.hadoop.hive.metastore.warehouse.dir=/user/hive/warehouse
  --conf "spark.sql.shuffle.partitions=${SHUFFLE_PARTITIONS}"
  --conf "spark.default.parallelism=${DEFAULT_PARALLELISM}"
  --conf "spark.sql.adaptive.enabled=${ADAPTIVE_ENABLED}"
)

if [[ -z "${HIVE_HOME:-}" ]]; then
  echo "HIVE_HOME is not set. Spark needs Hive config and the MySQL JDBC jar." >&2
  exit 1
fi

JDBC_JAR="$(find "${HIVE_HOME}/lib" -maxdepth 1 \( -name 'mysql-connector*.jar' -o -name 'mysql-connector-j*.jar' \) 2>/dev/null | head -n 1 || true)"
if [[ -n "${JDBC_JAR}" ]]; then
  SPARK_ARGS+=(
    --jars "${JDBC_JAR}"
    --driver-class-path "${JDBC_JAR}"
    --conf "spark.executor.extraClassPath=${JDBC_JAR}"
  )
  echo "Using MySQL JDBC jar: ${JDBC_JAR}"
else
  echo "MySQL JDBC jar not found under ${HIVE_HOME}/lib." >&2
  echo "Install mysql-connector-j and copy the jar to ${HIVE_HOME}/lib, then rerun this script." >&2
  exit 1
fi

if [[ ! -f "${JOB_FILE}" ]]; then
  echo "Spark job not found: ${JOB_FILE}" >&2
  exit 1
fi

if [[ ! -f "${METRICS_HELPER}" ]]; then
  echo "Spark metrics helper not found: ${METRICS_HELPER}" >&2
  exit 1
fi

source "${METRICS_HELPER}"

echo "Submitting Spark job: ${JOB_FILE}"
echo "Database: ${DATABASE}"
if [[ -n "${DT}" ]]; then
  echo "Partition dt: ${DT}"
fi
echo "Master: ${MASTER}, deploy mode: ${DEPLOY_MODE}"
echo "Spark resources: driver=${DRIVER_MEMORY}, executor=${EXECUTOR_MEMORY}, executor_cores=${EXECUTOR_CORES}, executors=${NUM_EXECUTORS}"
echo "Spark SQL: shuffle_partitions=${SHUFFLE_PARTITIONS}, default_parallelism=${DEFAULT_PARALLELISM}, adaptive=${ADAPTIVE_ENABLED}"

JOB_ARGS=(--database "${DATABASE}")
if [[ -n "${DT}" ]]; then
  JOB_ARGS+=(--dt "${DT}")
fi

run_spark_with_metrics \
  "area_recommendation" \
  spark-submit "${SPARK_ARGS[@]}" "${JOB_FILE}" "${JOB_ARGS[@]}"
