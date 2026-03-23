#!/usr/bin/env bash
set -euo pipefail

export HOME="${HOME:-/sandbox}"
export SHELL="${SHELL:-/bin/bash}"
export CODEMAN_PORT="${CODEMAN_PORT:-3000}"

WORKDIR="${1:-/sandbox/workspace}"

mkdir -p "${HOME}/.codeman" /sandbox/logs

cd "${WORKDIR}"
exec codeman web --port "${CODEMAN_PORT}"
