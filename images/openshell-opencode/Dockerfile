# syntax=docker/dockerfile:1.4

ARG BASE_IMAGE=ghcr.io/nvidia/openshell-community/sandboxes/base:latest
FROM ${BASE_IMAGE}

USER root

RUN apt-get update && apt-get install -y --no-install-recommends \
    fd-find \
    git-lfs \
    jq \
    less \
    ripgrep \
    tmux \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf /usr/bin/fdfind /usr/local/bin/fd

COPY policies/flex/opencode.yaml /etc/openshell/policy.yaml
COPY images/openshell-opencode/opencode-start.sh /usr/local/bin/opencode-start

RUN chmod +x /usr/local/bin/opencode-start \
    && mkdir -p /sandbox/.opencode /sandbox/.local/bin /sandbox/workspace \
    && chown -R sandbox:sandbox /sandbox/.opencode /sandbox/.local /sandbox/workspace

USER sandbox

ENTRYPOINT ["/bin/bash"]
