#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
PROJECT_DIR="${2:?project dir required}"
OPENCODE_PORT="${3:-4096}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

: "${TELEGRAM_BOT_TOKEN:?TELEGRAM_BOT_TOKEN required}"
: "${TELEGRAM_CHAT_ID:?TELEGRAM_CHAT_ID required}"

project_key="$(basename "${PROJECT_DIR}")"
session_name="opencode-telegram-mirror-${project_key//[^a-zA-Z0-9]/-}"
log_file="/tmp/${session_name}.log"

printf -v MIRROR_CMD 'env TELEGRAM_BOT_TOKEN=%q TELEGRAM_CHAT_ID=%q TELEGRAM_THREAD_ID=%q TELEGRAM_UPDATES_URL=%q TELEGRAM_SEND_URL=%q OPENCODE_URL=%q opencode-telegram-mirror-start %q' \
  "${TELEGRAM_BOT_TOKEN}" \
  "${TELEGRAM_CHAT_ID}" \
  "${TELEGRAM_THREAD_ID:-}" \
  "${TELEGRAM_UPDATES_URL:-}" \
  "${TELEGRAM_SEND_URL:-}" \
  "http://127.0.0.1:${OPENCODE_PORT}" \
  "${PROJECT_DIR}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc $(printf %q "set -euo pipefail; tmux kill-session -t ${session_name} >/dev/null 2>&1 || true; : > ${log_file}; tmux new-session -d -s ${session_name} ${MIRROR_CMD@Q}; sleep 3; tmux list-sessions | grep ${session_name} || true; cat ${log_file} || true; pgrep -af opencode-telegram-mirror || true")"
