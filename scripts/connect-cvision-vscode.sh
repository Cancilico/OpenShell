#!/usr/bin/env bash
set -euo pipefail

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"

exec openshell sandbox connect -g "${GATEWAY_NAME}" cancilico-opencode-cvision --editor vscode
