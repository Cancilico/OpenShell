#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/opencode/flex.env"

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host-http}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
"${ROOT_DIR}/scripts/register-host-gateway.sh"
PYTHON_BIN="$(${ROOT_DIR}/scripts/install-openshell-sdk.sh)"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl delete sandbox ${SANDBOX_NAME} -n openshell --ignore-not-found=true >/dev/null || true"

"${PYTHON_BIN}" "${ROOT_DIR}/scripts/create-sandbox-via-sdk.py" \
  --gateway "${GATEWAY_NAME}" \
  --name "${SANDBOX_NAME}" \
  --image "${SANDBOX_IMAGE}"

"${ROOT_DIR}/scripts/start-opencode-in-sandbox.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/validate-opencode-sandbox.sh" "${SANDBOX_NAME}"
