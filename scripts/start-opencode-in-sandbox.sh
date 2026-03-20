#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && \
   kubectl exec -n openshell ${SANDBOX_NAME} -- sh -lc 'if curl -sS http://127.0.0.1:4096/ >/dev/null 2>&1; then echo opencode-already-running; pgrep -af opencode || true; exit 0; fi; nohup opencode-start >/tmp/opencode.log 2>&1 & sleep 3; cat /tmp/opencode.log || true; pgrep -af opencode || true; curl -sS http://127.0.0.1:4096/ >/dev/null'"
