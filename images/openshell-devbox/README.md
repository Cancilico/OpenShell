# Developer Sandbox Image

Combined OpenShell sandbox image for the developer-sandbox archetype.

This image intentionally combines the main tools that earlier phases explored separately:

- OpenCode
- Codeman
- sandbox-hosted `code-server`
- `opencode-telegram-mirror`
- OpenClaw

The intent is one persistent sandbox per developer, with multiple repositories and one OpenClaw control plane inside it.

Current base image:

- `registry.cancilico.dev/openshell-opencode:0.1.3`

Added on top:

- `openclaw@2026.3.11`
- `aicodeman@0.4.3`
- `codeman-start`
- `openclaw-start`
- combined devbox policy at `policies/flex/devbox.yaml`

Build example:

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-devbox/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-devbox:0.1.2,push=true,oci-mediatypes=true \
  .
```
