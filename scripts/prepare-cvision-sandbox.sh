#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

"${ROOT_DIR}/scripts/prepare-devbox-sandbox.sh"

if [ -n "${GITHUB_TOKEN:-}" ]; then
  true
fi

"${ROOT_DIR}/scripts/validate-desktop-attach.sh" \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo
