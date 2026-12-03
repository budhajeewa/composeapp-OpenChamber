FROM ghcr.io/openchamber/openchamber:2.8.2

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential \
        conmon \
        crun \
        curl \
        fuse-overlayfs \
        jq \
        libffi-dev \
        libssl-dev \
        nano \
        netavark \
        passt \
        pkg-config \
        podman \
        python3-dev \
        python3-pip \
        python3-venv \
        ripgrep \
        slirp4netns \
        uidmap \
    && rm -rf /var/lib/apt/lists/*

# Defaults so rootless Podman works out of the box: Docker Hub search and a
# permissive image policy. Running containers additionally needs host-side
# activation (engine socket mount or subuid mapping); the binaries alone are
# not sufficient inside an unprivileged container.
RUN mkdir -p /etc/containers \
    && printf '%s\n' 'unqualified-search-registries = ["docker.io"]' > /etc/containers/registries.conf \
    && printf '%s\n' '{"default": [{"type": "insecureAcceptAnything"}]}' > /etc/containers/policy.json

# The image bundles an API-only OpenCode server. The full CLI provides the
# shared service and `opencode pair --remote` for away-from-home pairing.
RUN npm install -g --prefix /usr/local @opencode/cli@2.4.3 \
    && /usr/local/bin/opencode --version

ENV EDITOR=nano \
    VISUAL=nano

USER openchamber
