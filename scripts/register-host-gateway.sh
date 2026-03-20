#!/usr/bin/env bash
set -euo pipefail

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host-http}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
REMOTE_PORT="${REMOTE_PORT:-30051}"
LOCAL_PORT="${LOCAL_PORT:-33051}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
CONFIG_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}/openshell"
METADATA_DIR="${CONFIG_ROOT}/gateways/${GATEWAY_NAME}"
METADATA_FILE="${METADATA_DIR}/metadata.json"
EDGE_TOKEN_FILE="${METADATA_DIR}/edge_token"

mkdir -p "${METADATA_DIR}"

if ! python3 - <<PY
import socket, sys
s = socket.socket()
try:
    s.settimeout(0.5)
    ok = s.connect_ex(("127.0.0.1", ${LOCAL_PORT})) == 0
finally:
    s.close()
sys.exit(0 if ok else 1)
PY
then
  ssh -fN -i "${SSH_KEY}" -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
    -L "${LOCAL_PORT}:127.0.0.1:${REMOTE_PORT}" "${REMOTE_HOST}"
fi

cat > "${METADATA_FILE}" <<EOF
{
  "name": "${GATEWAY_NAME}",
  "gateway_endpoint": "http://127.0.0.1:${LOCAL_PORT}",
  "is_remote": true,
  "gateway_port": 0,
  "remote_host": "${REMOTE_HOST}",
  "resolved_host": "${REMOTE_HOST#*@}",
  "auth_mode": "cloudflare_jwt",
  "edge_team_domain": null,
  "edge_auth_url": null
}
EOF

printf 'bootstrap-local-token\n' > "${EDGE_TOKEN_FILE}"
printf '%s\n' "${GATEWAY_NAME}" > "${CONFIG_ROOT}/active_gateway"

openshell status -g "${GATEWAY_NAME}" >/dev/null
printf 'registered local bootstrap gateway %s at http://127.0.0.1:%s\n' "${GATEWAY_NAME}" "${LOCAL_PORT}"
