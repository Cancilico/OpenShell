#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=condition=Ready sandbox/${SANDBOX_NAME} -n openshell --timeout=300s >/dev/null && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'command -v openclaw >/dev/null && pgrep -af openclaw >/dev/null && test -f /sandbox/logs/openclaw-gateway.log && curl -sS -D - -o /tmp/openclaw-http.out http://127.0.0.1:18791/ >/dev/null 2>&1 && test -s /tmp/openclaw-http.out'"

printf 'openclaw sandbox validation passed for %s\n' "${SANDBOX_NAME}"
