#!/usr/bin/env bash
set -euo pipefail

export HOME="${HOME:-/sandbox}"

if [ ! -f "${HOME}/.openclaw/openclaw.json" ]; then
  export OPENCLAW_GATEWAY_TOKEN="${OPENCLAW_GATEWAY_TOKEN:-$(openssl rand -hex 32)}"
  export OPENCLAW_SYNTHETIC_API_KEY="${OPENCLAW_SYNTHETIC_API_KEY:-openshell-local-synthetic-key}"
  openclaw onboard \
    --non-interactive \
    --accept-risk \
    --mode local \
    --auth-choice synthetic-api-key \
    --synthetic-api-key "${OPENCLAW_SYNTHETIC_API_KEY}" \
    --secret-input-mode plaintext \
    --gateway-auth token \
    --gateway-token "${OPENCLAW_GATEWAY_TOKEN}" \
    --gateway-bind loopback \
    --gateway-port 18789 \
    --skip-channels \
    --skip-search \
    --skip-skills \
    --skip-ui \
    --skip-health
fi

pkill -f 'openclaw gateway run' >/dev/null 2>&1 || true
nohup openclaw gateway run >> /tmp/openclaw-gateway.log 2>&1 &
sleep 5

cat /tmp/openclaw-gateway.log 2>/dev/null || true
pgrep -af openclaw || true
