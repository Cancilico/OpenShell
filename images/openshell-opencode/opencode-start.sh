#!/usr/bin/env bash
set -euo pipefail

export HOME="${HOME:-/sandbox}"
export OPENCODE_CONFIG_DIR="${OPENCODE_CONFIG_DIR:-/sandbox/.opencode}"
export OPENCODE_PORT="${OPENCODE_PORT:-4096}"

mkdir -p "${OPENCODE_CONFIG_DIR}" /sandbox/workspace

printf 'Starting OpenCode server on port %s\n' "${OPENCODE_PORT}"
exec opencode serve --hostname 0.0.0.0 --port "${OPENCODE_PORT}"
