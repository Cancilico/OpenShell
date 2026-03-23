#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'mkdir -p /sandbox/logs; tmux kill-session -t openclaw-bootstrap >/dev/null 2>&1 || true; : > /sandbox/logs/openclaw-gateway.log; tmux new-session -d -s openclaw-bootstrap \"bash -lc \\\"openclaw-start >> /sandbox/logs/openclaw-gateway.log 2>&1; exec tail -f /sandbox/logs/openclaw-gateway.log\\\"\"; sleep 10; cat /sandbox/logs/openclaw-gateway.log || true; tmux list-sessions | grep openclaw-bootstrap || true; pgrep -af openclaw || true; curl -I -sS http://127.0.0.1:18791/ | sed -n \"1,20p\" || true'"
