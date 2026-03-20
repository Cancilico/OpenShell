# OpenCode Sandbox Image

Custom OpenShell sandbox image for OpenCode.

Current additions on top of the OpenShell community base image:

- `ripgrep`
- `fd`
- `jq`
- `tmux`
- `less`
- `git-lfs`
- `opencode-start` helper to launch `opencode serve`

Default image policy:

- `policies/flex/opencode.yaml`

Build example:

```bash
docker buildx build --builder oci-builder \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-opencode:0.1.0,push=true,oci-mediatypes=true \
  /workspaces/cancilico-openshell
```

Runtime example:

```bash
openshell sandbox create \
  --name cancilico-opencode-flex \
  --from registry.cancilico.dev/openshell-opencode:0.1.0 \
  --policy /workspaces/cancilico-openshell/policies/flex/opencode.yaml \
  --forward 4096 \
  -- opencode-start
```
