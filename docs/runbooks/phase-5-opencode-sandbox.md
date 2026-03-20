# Phase 5 OpenCode Sandbox Runbook

## Goal

Build the first custom OpenCode sandbox image, create one real sandbox on `openshell-1`, and verify that OpenCode can run there.

## Current image

- `registry.cancilico.dev/openshell-opencode:0.1.0`

## Inputs

- image build context: `images/openshell-opencode/`
- policy bundles:
  - `policies/flex/opencode.yaml`
  - `policies/hardened/opencode.yaml`
- profile env files:
  - `profiles/opencode/flex.env`
  - `profiles/opencode/hardened.env`

## Validation flow

### 1. Build and push the image

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-opencode/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-opencode:0.1.0,push=true,oci-mediatypes=true \
  .
```

### 2. Install local CLI if needed

```bash
./scripts/install-openshell-cli.sh
```

### 3. Prepare bootstrap prerequisites

```bash
./scripts/install-supervisor-on-host.sh
./scripts/register-host-gateway.sh
```

### 4. Create and validate the flex sandbox in one flow

```bash
./profiles/opencode/create-flex.sh
```

### 5. Hardened variant

```bash
./profiles/opencode/create-hardened.sh
```

## Current known bootstrap exceptions

- local CLI access uses a generated plaintext gateway metadata+tunnel helper rather than a clean registered remote gateway flow
- sandbox still needs a post-create `privileged=true` patch to get network namespace setup working on the dedicated host k3s deployment model
- supervisor binary is now installed through a dedicated helper, but still side-loaded onto the host at `/opt/openshell/bin/openshell-sandbox`

Treat all three as temporary bootstrap exceptions, not final platform design.
