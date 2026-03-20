#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/opencode/hardened.env"

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host-http}"

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
"${ROOT_DIR}/scripts/register-host-gateway.sh"

printf 'hardened OpenCode creation is not validated yet; policy injection still needs cleanup\n' >&2
exit 1
