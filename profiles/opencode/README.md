# OpenCode Profiles

Profiles for launching OpenCode sandboxes.

Current profile files:
- `flex.env`
- `hardened.env`
- `create-flex.sh`
- `create-hardened.sh`

These are Cancilico operator profiles, not upstream OpenShell-native profile objects.

Current bootstrap note:
- on the dedicated host k3s path, sandboxes currently need a post-create privileged patch to pass network namespace setup
- use `scripts/patch-sandbox-privileged.sh` after sandbox creation until that is solved structurally
