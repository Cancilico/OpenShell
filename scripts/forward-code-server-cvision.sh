#!/usr/bin/env bash
set -euo pipefail

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"
LOCAL_PORT="${LOCAL_PORT:-18080}"

exec openshell forward start -g "${GATEWAY_NAME}" "${LOCAL_PORT}" cancilico-opencode-cvision
