#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cd "${PROJECT_ROOT}/backend"
mvn clean package

echo "Backend jar built:"
ls -lh target/backend-1.0.0.jar

