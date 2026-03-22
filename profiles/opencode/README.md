# OpenCode Profiles

Profiles for launching OpenCode sandboxes.

Current profile files:
- `flex.env`
- `hardened.env`
- `create-flex.sh`
- `create-hardened.sh`
- `telegram-infra.env.example`

These are Cancilico operator profiles, not upstream OpenShell-native profile objects.

Current bootstrap note:
- `create-flex.sh` now creates the sandbox through the OpenShell Python SDK with a custom `pod_template`
- this removes the old post-create patch from the normal flex flow while keeping the sandbox spec in the OpenShell server store
- `create-hardened.sh` remains intentionally blocked until policy injection is cleaned up for a true hardened path
