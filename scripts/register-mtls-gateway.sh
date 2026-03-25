#!/usr/bin/env bash
set -euo pipefail

printf 'register-mtls-gateway.sh is legacy and no longer provisions shared client certificates.\n' >&2
printf 'Use scripts/enroll-mtls-gateway.sh for per-user, per-device enrollment instead.\n' >&2
exit 1
