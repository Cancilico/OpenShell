#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
PORT="${CODE_SERVER_PORT:-18080}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc '
    set -euo pipefail
    command -v code-server >/dev/null
    pgrep -af code-server >/dev/null
    curl -sS -D - -o /tmp/code-server-http.out http://127.0.0.1:${PORT}/ >/dev/null 2>&1 || true
    test -s /tmp/code-server-http.out
  '"

printf 'code-server sandbox validation passed for %s\n' "${SANDBOX_NAME}"
