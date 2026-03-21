#!/usr/bin/env bash
set -euo pipefail

REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
REMOTE_PORT="${REMOTE_PORT:-30051}"
LOCAL_PORT="${LOCAL_PORT:-33051}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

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

python3 - <<PY
import socket, sys
s = socket.socket()
try:
    s.settimeout(1.0)
    ok = s.connect_ex(("127.0.0.1", ${LOCAL_PORT})) == 0
finally:
    s.close()
sys.exit(0 if ok else 1)
PY

printf 'gateway tunnel ready on http://127.0.0.1:%s\n' "${LOCAL_PORT}"
