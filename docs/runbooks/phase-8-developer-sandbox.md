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

## Current repo set

- `cvision_superrepo`
- `cancilico-virtual-infrastructure-k3s`
- `knowledge-base`
- `agent-meta-control`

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

### 3. Sync the repo set

```bash
export GITHUB_TOKEN=$(gh auth token)
./scripts/sync-devbox-repos.sh cancilico-devbox-flex
```

### 4. Start browser fallback for the primary repo

```bash
./scripts/start-code-server-in-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo
```

### 5. Validate the combined sandbox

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

- `cpx42` / 16 GB: workable pilot
- `cpx52` / 32 GB: more realistic for serious daily use with multiple repos and concurrent LLM tooling

## Current caveats

- this is a first archetype, not a finished productized setup
- OpenCode is still started as a single long-lived session path here, not yet a polished multi-session supervisor model
- Telegram mirrors are still tactical and per-project where needed
- OpenClaw orchestration behavior across the repo set is not yet implemented beyond co-location in the same sandbox
