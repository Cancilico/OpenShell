# Phase 6 Telegram Mirror Runbook

## Goal

Run one Telegram-backed OpenCode sandbox on the OpenShell runtime.

## Current first-project target

- `infra`
- sandbox: `cancilico-opencode-flex`
- project dir: `/sandbox/workspace/infra`

## Image requirement

- `registry.cancilico.dev/openshell-opencode:0.1.2`

This image adds:

- Bun
- `opencode-telegram-mirror`
- `opencode-telegram-mirror-start`

## Local secret contract

Do not commit real bot secrets.

Use a local env file such as:

- `.local/openshell-telegram.env`

Recommended first contents:

```bash
TELEGRAM_BOT_TOKEN=...
TELEGRAM_CHAT_ID=...
TELEGRAM_THREAD_ID=
TELEGRAM_UPDATES_URL=
TELEGRAM_SEND_URL=
GITHUB_TOKEN=
```

## Validation flow

### 1. Build and push the updated OpenCode image

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-opencode/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-opencode:0.1.2,push=true,oci-mediatypes=true \
  .
```

### 2. Update the flex profile image tag

- set `SANDBOX_IMAGE=registry.cancilico.dev/openshell-opencode:0.1.2`

### 3. Recreate the sandbox

```bash
./profiles/opencode/create-flex.sh
```

### 4. Sync the first repo into the sandbox

```bash
source .local/openshell-telegram.env
./scripts/sync-repo-in-sandbox.sh \
  cancilico-opencode-flex \
  https://github.com/Cancilico/cancilico-virtual-infrastructure-k3s.git \
  /sandbox/workspace/infra \
  main
```

### 5. Start the mirror

```bash
source .local/openshell-telegram.env
./scripts/start-telegram-mirror-in-sandbox.sh \
  cancilico-opencode-flex \
  /sandbox/workspace/infra
```

### 6. Validate

```bash
./scripts/validate-telegram-mirror.sh cancilico-opencode-flex
```

## Notes

- this phase still uses the existing accepted no-fork substrate contract:
  - direct host endpoint
  - Python SDK custom-create wrapper
- for the first cutover, one project and one bot is enough
- keep multi-instance topic/orchestration work for later unless the first project proves stable
