#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:-cancilico-openclaw-flex}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
NAMESPACE="${NAMESPACE:-openshell}"
LOCAL_PORT="${LOCAL_PORT:-31879}"
SESSION_NAME="openclaw-ui-${SANDBOX_NAME}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && \
   tmux kill-session -t ${SESSION_NAME} >/dev/null 2>&1 || true && \
   tmux new-session -d -s ${SESSION_NAME} \"kubectl port-forward -n ${NAMESPACE} --address 0.0.0.0 pod/${SANDBOX_NAME} ${LOCAL_PORT}:18789\" && \
   sleep 3 && tmux list-sessions | grep ${SESSION_NAME}"

printf 'published %s UI via host port-forward on %s\n' "${SANDBOX_NAME}" "${LOCAL_PORT}"
