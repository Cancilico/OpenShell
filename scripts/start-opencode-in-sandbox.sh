#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
WORKDIR="${2:-}"
OPENCODE_PORT="${3:-4096}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

if [ -n "${WORKDIR}" ]; then
  START_CMD="cd ${WORKDIR} && export OPENCODE_PORT=${OPENCODE_PORT} OPENCODE_CONFIG_DIR=/sandbox/.opencode/primary && exec opencode-start"
else
  START_CMD="export OPENCODE_PORT=${OPENCODE_PORT} && exec opencode-start"
fi

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'mkdir -p /sandbox/.opencode /sandbox/logs; if curl -sS http://127.0.0.1:${OPENCODE_PORT}/ >/dev/null 2>&1; then echo opencode-already-running; pgrep -af opencode || true; exit 0; fi; nohup bash -lc \"${START_CMD}\" >> /sandbox/logs/opencode-primary.log 2>&1 & sleep 6; cat /sandbox/logs/opencode-primary.log || true; pgrep -af opencode || true; curl -sS http://127.0.0.1:${OPENCODE_PORT}/ >/dev/null'"
