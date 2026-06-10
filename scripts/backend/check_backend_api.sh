#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8081}"

echo "Checking backend APIs at ${BASE_URL}"

curl -s "${BASE_URL}/api/health"
echo
curl -s "${BASE_URL}/api/overview"
echo
curl -s "${BASE_URL}/api/areas/recommendation?limit=5"
echo
curl -s "${BASE_URL}/api/routes/efficiency?limit=5"
echo
curl -s "${BASE_URL}/api/delivery/compare?limit=5"
echo
curl -s "${BASE_URL}/api/traffic/pressure?limit=5"
echo

