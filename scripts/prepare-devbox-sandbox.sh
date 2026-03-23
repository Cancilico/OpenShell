#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# shellcheck source=/dev/null
source "${ROOT_DIR}/profiles/devbox/flex.env"

"${ROOT_DIR}/profiles/devbox/create-flex.sh"

if [ -n "${GITHUB_TOKEN:-}" ]; then
  "${ROOT_DIR}/scripts/sync-repo-in-sandbox.sh" \
    "${SANDBOX_NAME}" \
    "https://github.com/Cancilico/cvision_superrepo.git" \
    "/sandbox/workspace/cvision_superrepo" \
    "staging"
fi

"${ROOT_DIR}/scripts/start-opencode-in-sandbox.sh" "${SANDBOX_NAME}" "${PRIMARY_WORKDIR}" 4096
"${ROOT_DIR}/scripts/start-code-server-in-sandbox.sh" "${SANDBOX_NAME}" "${PRIMARY_WORKDIR}"
"${ROOT_DIR}/scripts/validate-code-server-sandbox.sh" "${SANDBOX_NAME}"
"${ROOT_DIR}/scripts/validate-devbox-sandbox.sh" "${SANDBOX_NAME}" "${PRIMARY_WORKDIR}"
