#!/usr/bin/env bash
set -euo pipefail

REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

for sandbox in cancilico-opencode-flex cancilico-opencode-agent-meta cancilico-opencode-cvision cancilico-opencode-knowledge-base; do
  ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
    "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${sandbox} -- bash -lc 'tmux kill-session -t opencode-telegram-mirror >/dev/null 2>&1 || true; pkill -f opencode-telegram-mirror >/dev/null 2>&1 || true'" >/dev/null 2>&1 || true
done

printf 'stopped legacy per-sandbox telegram mirror processes\n'
