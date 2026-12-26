# OpenChamber

Containerized OpenChamber and OpenCode. The agent, OpenChamber server, Git,
terminal, and sessions run inside the container. The host only opens the UI.

## Access

- UI: <http://localhost:3000> (`PORT_UI` in `.env`, default 3000)
- Tailscale: <https://openchamber.<tailnet>.ts.net/> when the Tailscale
  Service is configured (see Tailscale below)
- Password: `OPENCHAMBER_UI_PASSWORD` in `.env`
- Published on `127.0.0.1` only

## First run

1. Copy the example files (both are required for `up` to work;
   `-n` keeps your existing files):

   ```sh
   cp -n .env.example .env
   cp -n workspace.mounts.yaml.example workspace.mounts.yaml
   ```

   Set a UI password in `.env`. Set `OPENCHAMBER_LAN_URL` to the address
   other devices use to reach the app (for example the Tailscale Service
   URL), set a free `PORT_UI` if port 3000 is taken, and set `DATA_ROOT`
   and `WORKSPACE_PATH` to absolute host paths to keep persistent state
   and the workspace outside this folder (defaults: `./data`,
   `./workspace`).
2. Start the app in ComposeDeck, or run `podman compose up -d` from this folder.
3. Open <http://localhost:3000> (or your configured port).
4. Unlock with the password. **Trust this device** is optional.
5. Add a project folder under `/home/openchamber/workspaces`.
6. Connect a provider and choose a model.

## Projects and host directories

The container workspace is `/home/openchamber/workspaces`. Host folders must be
mounted there before the agent can use them.

Edit `workspace.mounts.yaml`:

```yaml
services:
  openchamber:
    volumes:
      - /path/to/project:/home/openchamber/workspaces/project:z
      - /path/to/reference:/home/openchamber/workspaces/reference:ro,z
```

Use absolute host paths. `:z` shares the SELinux label with other containers;
use `:Z` instead when the directory belongs only to this container. Use
`:ro,z` for read-only access.

After editing, recreate the app:

```sh
podman compose up -d
```

Bind mounts cannot be added to a running container, so the recreate is
required. To add and remove subdirectories without recreating, mount a parent
once under its own name:

```yaml
- /path/to/projects:/home/openchamber/workspaces/projects:z
```

Mounted host directories appear directly under `/home/openchamber/workspaces`.
Add each project there in the OpenChamber UI.

`compose.yaml` includes `workspace.mounts.yaml`; this requires Docker Compose
2.20 or newer. If a different compose provider does not support `include`, move
the volume entries into `compose.yaml`.

## Opening the UI

Start the app in ComposeDeck, then open <http://localhost:3000>. Use the
browser's install or PWA option if you want a standalone window.

## Tailscale

OpenChamber can be published through a Tailscale Service, which gives it the
stable address <https://openchamber.<your-tailnet>.ts.net/> with no port or
path. This uses the host's Tailscale client and its existing
`127.0.0.1:3000` port.

A Tailscale Service host must authenticate with a tagged identity (not a user
account) and run Tailscale 1.86 or later. Adding a tag to a node removes the
associated user account, so use a server or another node you are comfortable
tagging.

1. In the Tailscale admin console, open **Services**, choose **Advertise** →
   **Define a Service**, and create a service named `openchamber` with
   endpoint `tcp:443`. Its CLI name is `svc:openchamber`.
2. Verify the host is tagged (`sudo tailscale status --json | jq
   '.Self.Tags'`) and advertise OpenChamber on the service:

   ```sh
   sudo tailscale serve --service=svc:openchamber --https=443 http://127.0.0.1:3000
   ```

3. Approve the host under **Services** → **svc:openchamber** → **Service
   hosts** if it is not auto-approved. If tailnet ACLs restrict access, allow
   devices to reach `svc:openchamber` on port 443.
4. Set `OPENCHAMBER_LAN_URL` in `.env` to your service URL,
   `https://openchamber.<your-tailnet>.ts.net`, then run
   `podman compose up -d`.

Tailscale Serve reaches OpenChamber over the host loopback port, so no
trusted-proxy setting is required.

## Remote pairing

The image includes the OpenCode CLI. To pair a phone so it works away from home, enable **Settings → General → OpenCode Server → Use shared OpenCode service**, then run this in the container terminal and scan the QR with the OpenCode app:

```sh
opencode pair --remote --yes
```

The link is single-use and expires in five minutes. It uses OpenTunnel, so no port needs to be published. After the switch, OpenChamber shows an info banner; use **Add to OpenCode config** so its tools and session titles keep working with the shared service.

## Data

Persistent state lives under `DATA_ROOT` (default `./data`), and the default workspace under `WORKSPACE_PATH` (default `./workspace`).

- `DATA_ROOT/config` → `/home/openchamber/.config` — OpenChamber settings and OpenCode config
- `DATA_ROOT/local` → `/home/openchamber/.local` — OpenCode data, sessions, and provider auth
- `DATA_ROOT/ssh` → `/home/openchamber/.ssh` — generated SSH key
- `DATA_ROOT/gitconfig` → `/home/openchamber/.gitconfig` — default Git identity
- `DATA_ROOT/hindsight` → `/home/openchamber/.hindsight` — Hindsight coding-agent plugin config and logs
- `WORKSPACE_PATH` → `/home/openchamber/workspaces/_` — the default working directory

No host OpenChamber or OpenCode configuration is mounted.

## Security

The app runs rootless with `userns_mode: keep-id`, `cap_drop: ALL`,
`no-new-privileges`, and SELinux labels (`:z` for app data and the workspace;
`:z`/`:ro,z` for host mounts). It does not mount a container-engine socket or
the host home directory.

The agent can read and write `DATA_ROOT`, `WORKSPACE_PATH`, and every mounted
host directory. Use `:ro,z` for reference material. OpenChamber and the agent share
the container and user, so OpenChamber's stored tokens are readable by the
agent; keep tokens scoped and use separate containers if you need a stronger
separation. A kernel exploit is outside the container boundary; use a VM for
stronger isolation.

The agent and OpenChamber are intended to run in the container. Do not point
the app at a separate host-side OpenChamber or OpenCode server.

## Image

The image extends `ghcr.io/openchamber/openchamber:2.8.1` with Git, Bash,
Node.js, Bun, Python with pip, build tools, curl, jq, ripgrep, and nano
(set as `EDITOR` and `VISUAL`). OpenCode's
in-app updates are disabled in `DATA_ROOT/config/opencode/opencode.jsonc`.

To update, change the base tag in `Dockerfile`, then rebuild. The
image tag follows the compose project, so each checkout keeps its own
build:

```sh
podman compose build --pull
podman compose up -d --force-recreate
```

OpenChamber desktop-only features such as the browser panel, desktop tunnels,
and native integrations are unavailable in the web UI. Preview or dev servers
started inside the container need an explicit published port to be reachable
from the host.
