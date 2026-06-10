#!/usr/bin/env bash
set -euo pipefail

echo "Checking Spark prerequisites..."

if [[ -z "${JAVA_HOME:-}" ]]; then
  echo "JAVA_HOME is not set." >&2
  exit 1
fi
echo "JAVA_HOME=${JAVA_HOME}"
java -version

if [[ -z "${HADOOP_HOME:-}" ]]; then
  echo "HADOOP_HOME is not set." >&2
  exit 1
fi
echo "HADOOP_HOME=${HADOOP_HOME}"

if [[ -z "${HIVE_HOME:-}" ]]; then
  echo "HIVE_HOME is not set." >&2
  exit 1
fi
echo "HIVE_HOME=${HIVE_HOME}"

if [[ -z "${SPARK_HOME:-}" ]]; then
  echo "SPARK_HOME is not set." >&2
  exit 1
fi
echo "SPARK_HOME=${SPARK_HOME}"

if [[ ! -f "${HIVE_HOME}/conf/hive-site.xml" ]]; then
  echo "Missing Hive config: ${HIVE_HOME}/conf/hive-site.xml" >&2
  exit 1
fi
echo "Found Hive config: ${HIVE_HOME}/conf/hive-site.xml"

if [[ ! -f "${SPARK_HOME}/conf/hive-site.xml" ]]; then
  echo "Missing Spark Hive config: ${SPARK_HOME}/conf/hive-site.xml" >&2
  echo "Run ./scripts/spark/prepare_spark_hive_conf.sh first." >&2
  exit 1
fi
echo "Found Spark Hive config: ${SPARK_HOME}/conf/hive-site.xml"

JDBC_JAR="$(find "${HIVE_HOME}/lib" -maxdepth 1 \( -name 'mysql-connector*.jar' -o -name 'mysql-connector-j*.jar' \) 2>/dev/null | head -n 1 || true)"
if [[ -z "${JDBC_JAR}" ]]; then
  echo "Missing MySQL JDBC jar under ${HIVE_HOME}/lib." >&2
  echo "Expected a file like mysql-connector-j-8.4.0.jar." >&2
  exit 1
fi
echo "Found MySQL JDBC jar: ${JDBC_JAR}"

echo "Spark prerequisites check passed."
