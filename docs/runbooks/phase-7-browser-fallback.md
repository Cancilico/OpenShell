# Phase 7 Browser Fallback Runbook

## Goal

Add sandbox-hosted `code-server` as the browser fallback path for `cvision`.

Desktop `VS Code` / `Cursor` remains the default. Browser access is for fresh, external, or weak machines.

## Current sandbox target

- sandbox: `cancilico-devbox-flex`
- repo path: `/sandbox/workspace/cvision_superrepo`
- code-server port in sandbox: `18080`

## Image requirement

- `registry.cancilico.dev/openshell-opencode:0.1.3`

## Bring-up flow

### 1. Rebuild sandbox image

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-opencode/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-opencode:0.1.3,push=true,oci-mediatypes=true \
  .
```

### 2. Recreate the sandbox on the new image

```bash
export SANDBOX_NAME_OVERRIDE=cancilico-opencode-cvision
export SANDBOX_NAME_OVERRIDE=cancilico-devbox-flex
export SANDBOX_IMAGE_OVERRIDE=registry.cancilico.dev/openshell-devbox:0.1.2
GATEWAY_NAME=cancilico-host GITHUB_TOKEN="$(gh auth token)" ./scripts/prepare-cvision-sandbox.sh
```

### 3. Start sandbox-local code-server

```bash
./scripts/start-code-server-in-sandbox.sh \
  cancilico-opencode-cvision \
  /sandbox/workspace/cvision_superrepo
```

Becomes:

```bash
./scripts/start-code-server-in-sandbox.sh \
  cancilico-devbox-flex \
  /sandbox/workspace/cvision_superrepo
```

### 4. Validate sandbox-local code-server

```bash
./scripts/validate-code-server-sandbox.sh cancilico-devbox-flex
```

### 5. Local browser fallback via OpenShell forward

```bash
./scripts/forward-code-server-cvision.sh
```

Then open:

- `http://127.0.0.1:18080`

## Current limitation

This runbook validates browser fallback locally through OpenShell port forwarding.

It does **not** yet provide the full cluster-routed weak-machine/browser path through `cancilico-dev-cockpit` or protected external ingress.

That remains the next browser-control-plane step.
