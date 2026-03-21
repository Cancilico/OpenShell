#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/opencode/hardened.env"

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
"${ROOT_DIR}/scripts/ensure-gateway-tunnel.sh"

printf 'hardened OpenCode creation is not validated yet; policy injection still needs cleanup\n' >&2
exit 1
