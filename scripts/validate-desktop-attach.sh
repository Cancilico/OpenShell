#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"
REMOTE_PATH="${REMOTE_PATH:-}"

tmp_cfg="$(mktemp)"
trap 'rm -f "${tmp_cfg}"' EXIT

openshell sandbox ssh-config -g "${GATEWAY_NAME}" "${SANDBOX_NAME}" > "${tmp_cfg}"

ssh -F "${tmp_cfg}" "openshell-${SANDBOX_NAME}" "command -v opencode >/dev/null && command -v git >/dev/null && pwd >/dev/null"

if [ -n "${REMOTE_PATH}" ]; then
  ssh -F "${tmp_cfg}" "openshell-${SANDBOX_NAME}" "test -d ${REMOTE_PATH@Q}"
fi

printf 'desktop attach validation passed for %s via %s\n' "${SANDBOX_NAME}" "${GATEWAY_NAME}"
