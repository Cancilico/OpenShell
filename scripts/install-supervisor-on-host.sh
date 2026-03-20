#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="${OUTPUT_DIR:-${ROOT_DIR}/tmp/supervisor}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

if [ ! -f "${OUTPUT_DIR}/openshell-sandbox" ]; then
  "${ROOT_DIR}/scripts/build-supervisor-binary.sh"
fi

LOCAL_SHA="$(sha256sum "${OUTPUT_DIR}/openshell-sandbox" | awk '{print $1}')"
REMOTE_SHA="$(ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "sha256sum /opt/openshell/bin/openshell-sandbox 2>/dev/null | awk '{print \$1}'")"

if [ -n "${REMOTE_SHA}" ] && [ "${REMOTE_SHA}" = "${LOCAL_SHA}" ]; then
  printf 'supervisor binary already installed on host\n'
  exit 0
fi

scp -i "${SSH_KEY}" "${OUTPUT_DIR}/openshell-sandbox" "${REMOTE_HOST}:/tmp/openshell-sandbox"
ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "install -m 0755 /tmp/openshell-sandbox /opt/openshell/bin/openshell-sandbox && rm -f /tmp/openshell-sandbox && ls -l /opt/openshell/bin/openshell-sandbox"
