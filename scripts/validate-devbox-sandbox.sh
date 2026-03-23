#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
PRIMARY_WORKDIR="${2:?primary workdir required}"

./scripts/validate-opencode-sandbox.sh "${SANDBOX_NAME}"
./scripts/validate-openclaw-sandbox.sh "${SANDBOX_NAME}"
./scripts/validate-desktop-attach.sh "${SANDBOX_NAME}" "${PRIMARY_WORKDIR}"

printf 'developer sandbox validation passed for %s\n' "${SANDBOX_NAME}"
