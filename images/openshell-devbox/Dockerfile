# syntax=docker/dockerfile:1.4

ARG BASE_IMAGE=registry.cancilico.dev/openshell-opencode:0.1.3
ARG CODEMAN_VERSION=0.4.3
FROM ${BASE_IMAGE}

USER root

COPY images/openshell-devbox/patch-codeman.mjs images/openshell-devbox/cancilico-codeman-overrides.css /tmp/
COPY images/openshell-devbox/codeman-start.sh /usr/local/bin/codeman-start

RUN npm install -g --unsafe-perm "aicodeman@${CODEMAN_VERSION}" \
    && ln -sf "$(command -v aicodeman)" /usr/local/bin/codeman \
    && NODE_GLOBAL_ROOT="$(npm root -g)" \
    && node /tmp/patch-codeman.mjs "${NODE_GLOBAL_ROOT}/aicodeman" /tmp/cancilico-codeman-overrides.css \
    && npm cache clean --force

RUN npm install -g openclaw@2026.3.11

COPY policies/flex/devbox.yaml /etc/openshell/policy.yaml
COPY images/openshell-openclaw/openclaw-start.sh /usr/local/bin/openclaw-start

RUN chmod +x /usr/local/bin/openclaw-start /usr/local/bin/codeman-start \
    && mkdir -p /sandbox/.codeman /sandbox/.openclaw /sandbox/workspace /sandbox/logs \
    && chown -R sandbox:sandbox /sandbox/.codeman /sandbox/.openclaw /sandbox/workspace /sandbox/logs

USER sandbox

ENTRYPOINT ["/bin/bash"]
