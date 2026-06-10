#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SCRIPT_FILE="${PROJECT_ROOT}/skills/report-generation-skill/scripts/generate_report.py"

if [[ ! -f "${SCRIPT_FILE}" ]]; then
  echo "Report generation script not found: ${SCRIPT_FILE}" >&2
  exit 1
fi

python3 "${SCRIPT_FILE}"
