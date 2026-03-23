#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REPO_ENV_FILE="${2:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/profiles/devbox/repos.env.example}"

# shellcheck source=/dev/null
source "${REPO_ENV_FILE}"

for repo in ${REPOS}; do
  upper="$(printf '%s' "${repo}" | tr '[:lower:]' '[:upper:]')"
  url_var="REPO_URL_${upper}"
  dir_var="REPO_DIR_${upper}"
  branch_var="REPO_BRANCH_${upper}"
  ./scripts/sync-repo-in-sandbox.sh \
    "${SANDBOX_NAME}" \
    "${!url_var}" \
    "${!dir_var}" \
    "${!branch_var:-main}"
done
