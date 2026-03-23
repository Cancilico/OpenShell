#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:-cancilico-openclaw-flex}"
LOCAL_PORT="${LOCAL_PORT:-18791}"
GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"

TMP_CFG="$(mktemp)"
trap 'rm -f "${TMP_CFG}"' EXIT

openshell sandbox ssh-config -g "${GATEWAY_NAME}" "${SANDBOX_NAME}" > "${TMP_CFG}"
url="$($(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/get-openclaw-ui-url.sh "${SANDBOX_NAME}" "${LOCAL_PORT}")"

printf 'OpenClaw UI forwarding to http://127.0.0.1:%s\n' "${LOCAL_PORT}"
printf 'Open this URL: %s\n' "${url}"

exec ssh -F "${TMP_CFG}" -N -L "${LOCAL_PORT}:127.0.0.1:18791" "openshell-${SANDBOX_NAME}"
