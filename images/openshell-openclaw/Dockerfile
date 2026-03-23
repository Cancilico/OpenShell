# syntax=docker/dockerfile:1.4

ARG BASE_IMAGE=ghcr.io/nvidia/openshell-community/sandboxes/base:latest
FROM ${BASE_IMAGE}

USER root

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    jq \
    less \
    ripgrep \
    tmux \
    unzip \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g openclaw@2026.3.11

COPY policies/flex/openclaw.yaml /etc/openshell/policy.yaml
COPY images/openshell-openclaw/openclaw-start.sh /usr/local/bin/openclaw-start

RUN chmod +x /usr/local/bin/openclaw-start \
    && mkdir -p /sandbox/.openclaw /sandbox/workspace \
    && chown -R sandbox:sandbox /sandbox/.openclaw /sandbox/workspace

USER sandbox

ENTRYPOINT ["/bin/bash"]
