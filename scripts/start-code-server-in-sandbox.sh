#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
WORKDIR="${2:?workdir required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
PORT="${CODE_SERVER_PORT:-18080}"

printf -v CODE_SERVER_CMD 'env CODE_SERVER_PORT=%q code-server-start %q' \
  "${PORT}" \
  "${WORKDIR}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc $(printf %q "set -euo pipefail; mkdir -p /sandbox/logs; tmux kill-session -t code-server >/dev/null 2>&1 || true; : > /sandbox/logs/code-server.log; tmux new-session -d -s code-server ${CODE_SERVER_CMD@Q}; sleep 3; tmux list-sessions | grep code-server || true; cat /sandbox/logs/code-server.log || true; pgrep -af code-server || true")"
