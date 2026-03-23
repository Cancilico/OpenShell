# OpenClaw Sandbox Image

Custom OpenShell sandbox image for OpenClaw.

Current additions on top of the OpenShell community base image:

- `openclaw@2026.3.11`
- `tmux`
- `jq`
- `ripgrep`
- `openclaw-start` helper that onboards and starts the local OpenClaw gateway

Default image policy:

- `policies/flex/openclaw.yaml`

Build example:

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-openclaw/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-openclaw:0.1.0,push=true,oci-mediatypes=true \
  .
```
