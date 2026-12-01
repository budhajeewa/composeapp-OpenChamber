# OpenChamber

Containerized OpenChamber and OpenCode. The agent, OpenChamber server, Git,
terminal, and sessions run inside the container. The host only opens the UI.

## Access

- UI: <http://localhost:3000> (`PORT_UI` in `.env`, default 3000)
- Password: `OPENCHAMBER_UI_PASSWORD` in `.env`
- Published on `127.0.0.1` only

## First run

1. Copy the example files (both are required for `up` to work;
   `-n` keeps your existing files):

   ```sh
   cp -n .env.example .env
   cp -n workspace.mounts.yaml.example workspace.mounts.yaml
   ```

   Set a UI password in `.env`, and a free `PORT_UI` if port 3000 is
   taken (`OPENCHAMBER_LAN_URL` follows it automatically).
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

## Remote pairing

The image includes the OpenCode CLI. To pair a phone so it works away from home, enable **Settings → General → OpenCode Server → Use shared OpenCode service**, then run this in the container terminal and scan the QR with the OpenCode app:

```sh
opencode pair --remote --yes
```

The link is single-use and expires in five minutes. It uses OpenTunnel, so no port needs to be published. After the switch, OpenChamber shows an info banner; use **Add to OpenCode config** so its tools and session titles keep working with the shared service.

## Data

- `data/config` → `/home/openchamber/.config` — OpenChamber settings and OpenCode config
- `data/local` → `/home/openchamber/.local` — OpenCode data, sessions, and provider auth
- `data/ssh` → `/home/openchamber/.ssh` — generated SSH key
- `data/gitconfig` → `/home/openchamber/.gitconfig` — default Git identity
- `workspace` → `/home/openchamber/workspaces` — the working directory

No host OpenChamber or OpenCode configuration is mounted.

## Security

The app runs rootless with `userns_mode: keep-id`, `cap_drop: ALL`,
`no-new-privileges`, and SELinux labels (`:Z` for app data, `:z`/`:ro,z` for
host mounts). It does not mount a container-engine socket or the host home
directory.

The agent can read and write `data/`, `workspace/`, and every mounted host
directory. Use `:ro,z` for reference material. OpenChamber and the agent share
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
in-app updates are disabled in `data/config/opencode/opencode.jsonc`.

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
