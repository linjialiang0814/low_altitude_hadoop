#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cd "${PROJECT_ROOT}/hadoop-mapreduce"
mvn clean package

echo "MapReduce jar built:"
ls -lh target/hadoop-mapreduce-1.0.0.jar

