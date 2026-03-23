# syntax=docker/dockerfile:1.4

ARG BASE_IMAGE=registry.cancilico.dev/openshell-opencode:0.1.3
FROM ${BASE_IMAGE}

USER root

RUN npm install -g openclaw@2026.3.11

COPY policies/flex/devbox.yaml /etc/openshell/policy.yaml
COPY images/openshell-openclaw/openclaw-start.sh /usr/local/bin/openclaw-start

RUN chmod +x /usr/local/bin/openclaw-start \
    && mkdir -p /sandbox/.openclaw /sandbox/workspace /sandbox/logs \
    && chown -R sandbox:sandbox /sandbox/.openclaw /sandbox/workspace /sandbox/logs

USER sandbox

ENTRYPOINT ["/bin/bash"]
