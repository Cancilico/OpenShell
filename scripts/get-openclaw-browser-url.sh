#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:-cancilico-openclaw-flex}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
NODE_HOST="${NODE_HOST:-openshell-host.cancilico.dev}"
NODE_PORT="${NODE_PORT:-31879}"

token="$(ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'HOME=/root openclaw dashboard --no-open | sed -n \"s/^Dashboard URL: .*#token=//p\"'" | tr -d '\r\n')"

printf 'http://%s:%s/#token=%s\n' "${NODE_HOST}" "${NODE_PORT}" "${token}"
