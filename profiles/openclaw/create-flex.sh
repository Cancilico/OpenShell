#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/openclaw/flex.env"

SANDBOX_NAME="${SANDBOX_NAME_OVERRIDE:-${SANDBOX_NAME}}"
SANDBOX_IMAGE="${SANDBOX_IMAGE_OVERRIDE:-${SANDBOX_IMAGE}}"

export SUPERVISOR_SOURCE_MODE="${SUPERVISOR_SOURCE_MODE:-build}"
"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
PYTHON_BIN="$(${ROOT_DIR}/scripts/install-openshell-sdk.sh)"

"${PYTHON_BIN}" "${ROOT_DIR}/scripts/create-sandbox-via-sdk.py" \
  --gateway "${GATEWAY_NAME:-cancilico-host}" \
  --endpoint "${GATEWAY_ENDPOINT:-openshell-host.cancilico.dev:30051}" \
  --name "${SANDBOX_NAME}" \
  --image "${SANDBOX_IMAGE}"

"${ROOT_DIR}/scripts/start-openclaw-in-sandbox.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/validate-openclaw-sandbox.sh" "${SANDBOX_NAME}"
