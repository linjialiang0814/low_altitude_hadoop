#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
JOB_FILE="${PROJECT_ROOT}/spark-jobs/sync_ads_to_mysql.py"
METRICS_HELPER="${PROJECT_ROOT}/scripts/spark/spark_run_metrics.sh"
DATABASE="${DATABASE:-low_altitude_logistics}"
MYSQL_URL="${MYSQL_URL:-jdbc:mysql://localhost:3306/low_altitude_logistics?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai}"
MYSQL_USER="${MYSQL_USER:-low_altitude_app}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-low_altitude_app_123}"
MASTER="${SPARK_MASTER:-yarn}"
DEPLOY_MODE="${SPARK_DEPLOY_MODE:-client}"
DRIVER_MEMORY="${SPARK_DRIVER_MEMORY:-1g}"
EXECUTOR_MEMORY="${SPARK_EXECUTOR_MEMORY:-1g}"
EXECUTOR_CORES="${SPARK_EXECUTOR_CORES:-1}"
NUM_EXECUTORS="${SPARK_NUM_EXECUTORS:-1}"
SHUFFLE_PARTITIONS="${SPARK_SQL_SHUFFLE_PARTITIONS:-4}"
ADAPTIVE_ENABLED="${SPARK_ADAPTIVE_ENABLED:-true}"
DEFAULT_PARALLELISM="${SPARK_DEFAULT_PARALLELISM:-4}"

if [[ -z "${HIVE_HOME:-}" ]]; then
  echo "HIVE_HOME is not set." >&2
  exit 1
fi

JDBC_JAR="$(find "${HIVE_HOME}/lib" -maxdepth 1 \( -name 'mysql-connector*.jar' -o -name 'mysql-connector-j*.jar' \) 2>/dev/null | head -n 1 || true)"
if [[ -z "${JDBC_JAR}" ]]; then
  echo "MySQL JDBC jar not found under ${HIVE_HOME}/lib." >&2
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

run_spark_with_metrics \
  "sync_ads_to_mysql" \
  spark-submit \
  --master "${MASTER}" \
  --deploy-mode "${DEPLOY_MODE}" \
  --driver-memory "${DRIVER_MEMORY}" \
  --executor-memory "${EXECUTOR_MEMORY}" \
  --executor-cores "${EXECUTOR_CORES}" \
  --num-executors "${NUM_EXECUTORS}" \
  --jars "${JDBC_JAR}" \
  --driver-class-path "${JDBC_JAR}" \
  --conf "spark.executor.extraClassPath=${JDBC_JAR}" \
  --conf spark.sql.warehouse.dir=/user/hive/warehouse \
  --conf "spark.sql.shuffle.partitions=${SHUFFLE_PARTITIONS}" \
  --conf "spark.default.parallelism=${DEFAULT_PARALLELISM}" \
  --conf "spark.sql.adaptive.enabled=${ADAPTIVE_ENABLED}" \
  "${JOB_FILE}" \
  --hive-database "${DATABASE}" \
  --mysql-url "${MYSQL_URL}" \
  --mysql-user "${MYSQL_USER}" \
  --mysql-password "${MYSQL_PASSWORD}"
