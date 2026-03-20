# Foundation Cleanup Runbook

## Goal

Pause later feature phases and focus on making the OpenShell substrate itself clean, repeatable, and explainable.

## Current foundation blockers

### 1. Supervisor provisioning is still side-loaded

Current state:

- the OpenShell sandbox supervisor must exist at `/opt/openshell/bin/openshell-sandbox`
- we currently provide it through `scripts/build-supervisor-binary.sh` and `scripts/install-supervisor-on-host.sh`

Why this is still debt:

- it is reproducible now, but not yet part of a single host bootstrap story
- the dedicated host is not yet self-sufficient without a workstation-side build/install step

### 2. Gateway registration still uses a bootstrap-local plaintext tunnel

Current state:

- `scripts/register-host-gateway.sh` generates local gateway metadata
- it relies on an SSH local port forward and a synthetic `edge_token`

Why this is still debt:

- this is a workable bootstrap path, not the final operator experience
- the final design should use a cleaner gateway registration/auth story

### 3. Sandbox creation still needs a privileged patch

Current state:

- OpenCode sandbox creation succeeds only after `scripts/patch-sandbox-privileged.sh`
- the patch also mounts `/run/netns` from the host and upgrades the sandbox security context

Why this is still debt:

- this means the current dedicated-host k3s path is not yet aligned with OpenShell's native sandbox expectations
- the runtime is usable, but the substrate is not yet elegant

### Current structural finding

The current dedicated-host k3s deployment model needs more than just `privileged=true` for proxy-mode sandboxes.

Observed requirement for working OpenCode sandboxes:

- `privileged=true`
- explicit host mount of `/run/netns`
- `mountPropagation: Bidirectional` on that mount

Why this matters:

- OpenShell-generated sandbox pods currently mount `/opt/openshell/bin` for the supervisor binary
- they do not natively include the `/run/netns` hostPath + propagation setup we needed for proxy-mode sandboxes on this host model
- that makes this a substrate-level mismatch, not just a convenience problem

### Likely clean resolution paths

1. patch or fork the sandbox pod generation path so proxy-mode sandboxes get the required `/run/netns` mount and privilege contract automatically
2. adopt a more native OpenShell deployment model where this host/runtime assumption is already satisfied

Until one of those is chosen, later phases should treat the sandbox patch as a temporary exception, not as the desired steady state

## Cleanup order

Do these in order:

1. make supervisor provisioning part of the expected foundation bootstrap path
2. keep the local gateway registration bootstrap path, but document it as a temporary transport layer rather than a feature path
3. investigate and reduce the privileged sandbox patch into either:
   - a host/runtime prerequisite fix, or
   - an explicit supported sandbox-class contract
4. if step 3 cannot be resolved without changing upstream sandbox pod generation, treat that as a fork-trigger candidate

Do not start Telegram or OpenClaw implementation work until item 3 is understood better.

## Current reusable baseline

The following are now considered stable enough to build on:

- dedicated OpenShell host exists and is healthy
- OpenShell gateway and sandbox controller run on the host
- cluster-side bridge, ingress, and auth are working
- first OpenCode sandbox image builds and runs after the current bootstrap patch flow

The following are not yet clean enough to build on as final platform behavior:

- plaintext local gateway metadata/tunnel registration
- post-create sandbox patch for network namespace support
- workstation-side supervisor build/install dependency

## Validation checklist

- host contract passes
- gateway validation passes
- `profiles/opencode/create-flex.sh` completes successfully
- OpenCode responds on sandbox-local port `4096`
- remaining exceptions are documented, not hidden
