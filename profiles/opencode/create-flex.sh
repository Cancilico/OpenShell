#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/opencode/flex.env"

SANDBOX_NAME="${SANDBOX_NAME_OVERRIDE:-${SANDBOX_NAME}}"
SANDBOX_IMAGE="${SANDBOX_IMAGE_OVERRIDE:-${SANDBOX_IMAGE}}"
SANDBOX_POLICY="${SANDBOX_POLICY_OVERRIDE:-${SANDBOX_POLICY}}"
SANDBOX_FORWARD_PORT="${SANDBOX_FORWARD_PORT_OVERRIDE:-${SANDBOX_FORWARD_PORT}}"
SANDBOX_COMMAND="${SANDBOX_COMMAND_OVERRIDE:-${SANDBOX_COMMAND}}"

REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"
GATEWAY_ENDPOINT="${GATEWAY_ENDPOINT:-openshell-host.cancilico.dev:30051}"

if [ "${GATEWAY_NAME}" = "cancilico-host" ]; then
  export SUPERVISOR_SOURCE_MODE="${SUPERVISOR_SOURCE_MODE:-build}"
fi

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
PYTHON_BIN="$(${ROOT_DIR}/scripts/install-openshell-sdk.sh)"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl delete sandbox ${SANDBOX_NAME} -n openshell --ignore-not-found=true >/dev/null || true"

"${PYTHON_BIN}" "${ROOT_DIR}/scripts/create-sandbox-via-sdk.py" \
  --gateway "${GATEWAY_NAME}" \
  --endpoint "${GATEWAY_ENDPOINT}" \
  --name "${SANDBOX_NAME}" \
  --image "${SANDBOX_IMAGE}"

"${ROOT_DIR}/scripts/start-opencode-in-sandbox.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/validate-opencode-sandbox.sh" "${SANDBOX_NAME}"
