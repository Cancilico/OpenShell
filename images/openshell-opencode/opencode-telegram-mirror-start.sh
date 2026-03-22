#!/usr/bin/env bash
set -euo pipefail

export HOME="${HOME:-/sandbox}"
export OPENCODE_URL="${OPENCODE_URL:-http://127.0.0.1:4096}"

PROJECT_DIR="${1:-/sandbox/workspace}"
SESSION_ID="${2:-}"

if [ -n "${SESSION_ID}" ]; then
  exec opencode-telegram-mirror "${PROJECT_DIR}" "${SESSION_ID}"
fi

exec opencode-telegram-mirror "${PROJECT_DIR}"
