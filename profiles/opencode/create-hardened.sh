#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/opencode/hardened.env"

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host-http}"

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
"${ROOT_DIR}/scripts/register-host-gateway.sh"

if openshell sandbox list -g "${GATEWAY_NAME}" | awk 'NR>1 {print $1}' | grep -qx "${SANDBOX_NAME}"; then
  openshell sandbox delete -g "${GATEWAY_NAME}" "${SANDBOX_NAME}"
fi

if ! openshell sandbox create \
  -g "${GATEWAY_NAME}" \
  --name "${SANDBOX_NAME}" \
  --from "${SANDBOX_IMAGE}" \
  --policy "${SANDBOX_POLICY}" \
  --forward "${SANDBOX_FORWARD_PORT}" \
  --no-auto-providers \
  -- "${SANDBOX_COMMAND}"
then
  if ! openshell sandbox list -g "${GATEWAY_NAME}" | awk 'NR>1 {print $1}' | grep -qx "${SANDBOX_NAME}"; then
    exit 1
  fi
fi

"${ROOT_DIR}/scripts/patch-sandbox-privileged.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/start-opencode-in-sandbox.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/validate-opencode-sandbox.sh" "${SANDBOX_NAME}"
