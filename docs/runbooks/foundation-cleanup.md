# Foundation Cleanup Runbook

## Goal

Pause later feature phases and focus on making the OpenShell substrate itself clean, repeatable, and explainable.

## Current foundation blockers

### 1. Supervisor provisioning is still side-loaded

Current state:

- the OpenShell sandbox supervisor must exist at `/opt/openshell/bin/openshell-sandbox`
- we currently provide it through `scripts/install-supervisor-on-host.sh`, which now extracts the binary from the published upstream cluster image directly on the host

Why this is still debt:

- it is reproducible now, but still not part of a single host bootstrap story
- the host still relies on an explicit post-provision install step rather than provisioning the supervisor as part of the first-class bootstrap flow

### 2. Gateway registration still uses a bootstrap-local plaintext tunnel

Current state:

- `scripts/ensure-gateway-tunnel.sh` provides a local SSH port forward to the host gateway
- the current flex flow talks directly to `127.0.0.1:33051` through the Python SDK

Why this is still debt:

- this is a workable bootstrap path, not the final operator experience
- the final design should use a cleaner gateway registration/auth story that does not depend on a workstation-local tunnel

### 3. Sandbox pod-generation mismatch on the native create path

Current state:

- the native OpenShell CLI `CreateSandbox` path still generates a pod template that is missing the `/run/netns` host mount needed for proxy-mode sandboxes on this host model
- we now avoid the old post-create patch in the normal flex flow by creating the sandbox through the OpenShell Python SDK with a custom `pod_template`
- the deprecated post-create patch helper has been removed from the normal operator flow

Why this is still debt:

- this means the current dedicated-host k3s path is not yet aligned with the stock CLI sandbox creation path
- the runtime is usable, and we now have a no-fork API-level workaround, but the substrate still depends on a custom creation wrapper

### Current structural finding

The current dedicated-host k3s deployment model needs more than just `privileged=true` for proxy-mode sandboxes.

Observed requirement for working OpenCode sandboxes:

- `privileged=true`
- explicit host mount of `/run/netns`
- `mountPropagation: Bidirectional` on that mount

Why this matters:

- OpenShell-generated sandbox pods currently mount `/opt/openshell/bin` for the supervisor binary
- they do not natively include the `/run/netns` hostPath + propagation setup we needed for proxy-mode sandboxes on this host model
- the current no-fork workaround is the OpenShell Python SDK with a custom `pod_template`
- that proves the substrate can work without forking, but also proves the stock CLI path is currently incomplete for this environment

## Current conclusion

We do not need a fork yet.

The current cleanest no-fork substrate contract is:

- dedicated host foundation bootstrap installs the supervisor binary from the published upstream cluster image
- local SSH tunnel provides temporary operator access to the host gateway endpoint
- sandbox creation for proxy-mode sandboxes goes through the OpenShell Python SDK with a custom `pod_template`

This is not the final UX, but it is a reproducible no-fork foundation.

### Likely clean resolution paths

1. continue using the OpenShell Python SDK custom-create wrapper as the interim no-fork solution
2. patch or fork the sandbox pod generation path so proxy-mode sandboxes get the required `/run/netns` mount and privilege contract automatically
3. adopt a more native OpenShell deployment model where this host/runtime assumption is already satisfied

Until one of those is chosen, later phases should treat the sandbox patch as a temporary exception, not as the desired steady state

## Cleanup order

Do these in order:

1. make supervisor provisioning part of the expected foundation bootstrap path
2. keep the local gateway registration bootstrap path, but document it as a temporary transport layer rather than a feature path
3. decide whether the Python SDK custom-create wrapper is an acceptable interim substrate contract for upcoming phases
4. if stock CLI `CreateSandbox` support becomes mandatory soon, treat missing `/run/netns` pod-template support as a fork-trigger candidate

Do not start Telegram or OpenClaw implementation work until item 3 is understood better.

## Current reusable baseline

The following are now considered stable enough to build on:

- dedicated OpenShell host exists and is healthy
- OpenShell gateway and sandbox controller run on the host
- cluster-side bridge, ingress, and auth are working
- first OpenCode sandbox image builds and runs after the current bootstrap patch flow

The following are not yet clean enough to build on as final platform behavior:

- local SSH tunnel dependency for operator access
- stock CLI `CreateSandbox` path lacking the required `/run/netns` pod-template support on this host model
- supervisor install still being an explicit post-provision step instead of a built-in host bootstrap step

## Validation checklist

- host contract passes
- gateway validation passes
- `profiles/opencode/create-flex.sh` completes successfully
- OpenCode responds on sandbox-local port `4096`
- remaining exceptions are documented, not hidden
