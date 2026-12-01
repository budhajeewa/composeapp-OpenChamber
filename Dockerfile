FROM ghcr.io/openchamber/openchamber:2.8.2

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential \
        curl \
        jq \
        libffi-dev \
        libssl-dev \
        nano \
        pkg-config \
        python3-dev \
        python3-pip \
        python3-venv \
        ripgrep \
    && rm -rf /var/lib/apt/lists/*

# The image bundles an API-only OpenCode server. The full CLI provides the
# shared service and `opencode pair --remote` for away-from-home pairing.
RUN npm install -g --prefix /usr/local @opencode/cli@2.4.3 \
    && /usr/local/bin/opencode --version

ENV EDITOR=nano \
    VISUAL=nano

USER openchamber
