FROM ghcr.io/openchamber/openchamber:2.10.2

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
# Global npm packages are declared in deps/package.json (single source of
# truth, kept current by Dependabot's npm ecosystem) and installed here.
#
# Install locally and copy into the global prefix instead of using `npm -g`:
# npm's global install ignores --omit=optional, so @opencode/cli would pull
# all four Linux x64 variants (~1 GB). A local install omits the optional
# packages, and @opencode/cli's postinstall fetches only the matching binary.
COPY deps/package.json /tmp/deps/package.json
RUN cd /tmp/deps \
    && npm install --omit=optional --omit=dev --no-audit --no-fund \
    && cp -a node_modules/. /usr/local/lib/node_modules/ \
    && for bin in node_modules/.bin/*; do \
         [ -e "$bin" ] || continue; \
         ln -sf "/usr/local/lib/node_modules/.bin/$(basename "$bin")" "/usr/local/bin/$(basename "$bin")"; \
       done \
    && cd / \
    && rm -rf /tmp/deps /root/.npm \
    && /usr/local/bin/opencode --version

ENV EDITOR=nano \
    VISUAL=nano

USER openchamber
