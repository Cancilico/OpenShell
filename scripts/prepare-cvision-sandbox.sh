#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

export SANDBOX_NAME_OVERRIDE="cancilico-opencode-cvision"
"${ROOT_DIR}/profiles/opencode/create-flex.sh"

if [ -n "${GITHUB_TOKEN:-}" ]; then
  "${ROOT_DIR}/scripts/sync-repo-in-sandbox.sh" \
    cancilico-opencode-cvision \
    https://github.com/Cancilico/cvision_superrepo.git \
    /sandbox/workspace/cvision_superrepo \
    staging
fi

"${ROOT_DIR}/scripts/validate-desktop-attach.sh" \
  cancilico-opencode-cvision \
  /sandbox/workspace/cvision_superrepo
