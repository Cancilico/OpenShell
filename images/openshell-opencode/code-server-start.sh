#!/usr/bin/env bash
set -euo pipefail

export HOME="${HOME:-/sandbox}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-/sandbox/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-/sandbox/.local/share}"

PORT="${CODE_SERVER_PORT:-18080}"
WORKDIR="${1:-/sandbox/workspace}"
TRUSTED_ORIGINS="${CODE_SERVER_TRUSTED_ORIGINS:-http://127.0.0.1:${PORT},http://localhost:${PORT}}"

mkdir -p /sandbox/.config/code-server /sandbox/.local/share/code-server

exec code-server \
  --bind-addr "0.0.0.0:${PORT}" \
  --auth none \
  --disable-telemetry \
  --trusted-origins "${TRUSTED_ORIGINS}" \
  "${WORKDIR}"
