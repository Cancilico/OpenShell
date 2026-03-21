#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

"${ROOT_DIR}/scripts/install-supervisor-on-host.sh"
"${ROOT_DIR}/scripts/ensure-gateway-tunnel.sh"

printf 'foundation bootstrap complete\n'
