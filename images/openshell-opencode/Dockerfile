# syntax=docker/dockerfile:1.4

ARG BASE_IMAGE=ghcr.io/nvidia/openshell-community/sandboxes/base:latest
ARG OPENCODE_TELEGRAM_MIRROR_REF=master
FROM ${BASE_IMAGE}

ARG OPENCODE_TELEGRAM_MIRROR_REF

USER root

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    fd-find \
    git-lfs \
    jq \
    less \
    ripgrep \
    tmux \
    unzip \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf /usr/bin/fdfind /usr/local/bin/fd

RUN curl -fsSL https://bun.sh/install | bash \
    && ln -sf /root/.bun/bin/bun /usr/local/bin/bun

RUN git clone --depth 1 --branch "${OPENCODE_TELEGRAM_MIRROR_REF}" \
    "https://github.com/ajoslin/opencode-telegram-mirror.git" /opt/opencode-telegram-mirror \
    && cd /opt/opencode-telegram-mirror \
    && python3 -c "from pathlib import Path; path = Path('/opt/opencode-telegram-mirror/src/main.ts'); text = path.read_text(); replacements = {'model: { providerID: \"opencode\", modelID: \"glm-4.7-free\" }': 'model: { providerID: \"opencode\", modelID: \"mimo-v2-omni-free\" }', 'model: { providerID: \"opencode\", modelID: \"mimo-v2-flash-free\" }': 'model: { providerID: \"opencode\", modelID: \"mimo-v2-omni-free\" }'}; changed = text; [changed := changed.replace(k, v) for k, v in replacements.items()]; path.write_text(changed)" \
    && bun install --frozen-lockfile

COPY policies/flex/opencode.yaml /etc/openshell/policy.yaml
COPY images/openshell-opencode/opencode-start.sh /usr/local/bin/opencode-start
COPY images/openshell-opencode/opencode-telegram-mirror-start.sh /usr/local/bin/opencode-telegram-mirror-start

RUN printf '%s\n' '#!/usr/bin/env bash' 'exec /usr/local/bin/bun run /opt/opencode-telegram-mirror/src/main.ts "$@"' > /usr/local/bin/opencode-telegram-mirror \
    && chmod +x /usr/local/bin/opencode-telegram-mirror /usr/local/bin/opencode-start /usr/local/bin/opencode-telegram-mirror-start \
    && mkdir -p /sandbox/.opencode /sandbox/.local/bin /sandbox/workspace \
    && chown -R sandbox:sandbox /sandbox/.opencode /sandbox/.local /sandbox/workspace

USER sandbox

ENTRYPOINT ["/bin/bash"]
