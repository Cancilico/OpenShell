# Phase 8 Developer Sandbox Archetype

## Goal

Pivot away from the per-repository OpenClaw model and define the intended developer experience more clearly:

- one persistent sandbox per developer
- multiple repositories inside that sandbox
- one OpenClaw control plane inside the sandbox
- one or more OpenCode sessions inside the sandbox
- desktop editor attachment as the primary path
- browser fallback as secondary

## Why this pivots from the earlier OpenClaw family

OpenClaw's documented model is a persistent multi-channel gateway and assistant control plane.

That makes it a better fit for:

- one orchestrator inside a developer sandbox

than for:

- one OpenClaw runtime per repository sandbox

The earlier `openshell-openclaw` work remains useful as a runtime proof, but not as the final DevEx model.

## Current image

- `registry.cancilico.dev/openshell-devbox:0.1.0`

## Current sandbox

- `cancilico-devbox-flex`

## Current active repo set

- `cvision_superrepo` - primary desktop/browser path on `4096`
- `cancilico-virtual-infrastructure-k3s` - OpenCode workflow on `4101`
- `knowledge-base` - OpenCode workflow on `4103`
- `agent-meta-control` - OpenCode workflow on `4104`

## Validation flow

### 1. Build and push the combined image

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-devbox/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-devbox:0.1.0,push=true,oci-mediatypes=true \
  .
```

### 2. Create the devbox sandbox

```bash
./profiles/devbox/create-flex.sh
```

### 3. Sync the active repo set

```bash
export GITHUB_TOKEN=$(gh auth token)
./scripts/sync-repo-in-sandbox.sh cancilico-devbox-flex https://github.com/Cancilico/cvision_superrepo.git /sandbox/workspace/cvision_superrepo staging
./scripts/sync-repo-in-sandbox.sh cancilico-devbox-flex https://github.com/Cancilico/cancilico-virtual-infrastructure-k3s.git /sandbox/workspace/cancilico-virtual-infrastructure-k3s main
./scripts/sync-repo-in-sandbox.sh cancilico-devbox-flex https://github.com/AITechTim/knowledge-base.git /sandbox/workspace/knowledge-base main
./scripts/sync-repo-in-sandbox.sh cancilico-devbox-flex https://github.com/AITechTim/agent-meta-control.git /sandbox/workspace/agent-meta-control main
```

### 4. Start the active OpenCode services inside the devbox

```bash
./scripts/start-opencode-in-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo \
  4096
./scripts/start-opencode-in-sandbox.sh cancilico-devbox-flex /sandbox/workspace/cancilico-virtual-infrastructure-k3s 4101
./scripts/start-opencode-in-sandbox.sh cancilico-devbox-flex /sandbox/workspace/knowledge-base 4103
./scripts/start-opencode-in-sandbox.sh cancilico-devbox-flex /sandbox/workspace/agent-meta-control 4104
```

### 5. Start browser fallback for the primary repo

```bash
./scripts/start-code-server-in-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo
```

### 6. Optional: move the `cvision` Telegram mirror into the devbox

```bash
source /workspaces/cancilico-dev-cockpit/.local/dev-cockpit-openbao.env
ssh -i ~/.ssh/cancilico_k3s_ed25519 root@116.203.158.110 \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell cancilico-opencode-cvision -- bash -lc 'tmux kill-session -t opencode-telegram-mirror >/dev/null 2>&1 || true; pkill -f opencode-telegram-mirror >/dev/null 2>&1 || true'"
TELEGRAM_BOT_TOKEN="$TELEGRAM_BOT_TOKEN_CVISION" \
TELEGRAM_CHAT_ID="$TELEGRAM_CHAT_ID_CVISION" \
./scripts/start-telegram-mirror-in-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo \
  4096
```

### 7. Validate the combined sandbox

```bash
./scripts/validate-devbox-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo
```

## Resource note

This model is much closer to the original dev-cockpit workflow and should probably be treated as:

- one sandbox per developer

not:

- one shared sandbox for everyone

Expected Hetzner sizing:

- `cpx42` / 16 GB: workable pilot for one primary repo plus shared orchestration inside the devbox
- `cpx52` / 32 GB: more realistic once multiple larger repos and concurrent LLM tooling become normal in the same sandbox

Observed current steady-state on `cpx42` after enabling the extra OpenCode workflows:

- devbox pod memory: about `1.27 Gi`
- host memory used: about `2.8 Gi`
- host memory available: about `13 Gi`

So the current four-repo setup is acceptable on the existing node, but larger repo sets or more mirrors/build activity will push us toward `32 Gi` sooner.

## Current caveats

- this is a first archetype, not a finished productized setup
- OpenCode currently runs as one primary long-lived session path for the main repo inside the devbox
- additional repositories are now supported as active OpenCode paths, but we should still watch memory growth before adding more always-on services
- Telegram mirrors are still tactical and per-project where needed, even when migrating selected projects into the same devbox
- OpenClaw orchestration behavior across the repo set is not yet implemented beyond co-location in the same sandbox
