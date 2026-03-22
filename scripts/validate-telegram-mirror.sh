#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc '
    set -euo pipefail
    command -v opencode-telegram-mirror >/dev/null
    pgrep -af opencode-telegram-mirror >/dev/null
    test -f /tmp/opencode-telegram-mirror.log
  '"

printf 'telegram mirror validation passed for %s\n' "${SANDBOX_NAME}"
