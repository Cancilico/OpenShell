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
./scripts/install-openshell-sdk.sh >/dev/null
```

### 4. Create and validate the flex sandbox in one flow

```bash
./profiles/opencode/create-flex.sh
```

### 5. Hardened variant

```bash
./profiles/opencode/create-hardened.sh
```

Current note:

- the flex path now avoids the old post-create patch by creating the sandbox through the OpenShell Python SDK with the required `pod_template` fields
- the hardened path is still blocked until clean policy injection is solved

## Current known bootstrap exceptions

- local CLI access uses a generated plaintext gateway metadata+tunnel helper rather than a clean registered remote gateway flow
- sandbox creation now works cleanly for the flex path via the OpenShell Python SDK with a custom `pod_template`
- supervisor binary is now installed through a dedicated helper that extracts it from the published upstream cluster image, but it is still side-loaded onto the host at `/opt/openshell/bin/openshell-sandbox`
- stock CLI `openshell sandbox create` still does not express the required pod template for this host model

Treat all three as temporary bootstrap exceptions, not final platform design.
