# Claudocker

Docker sandbox for running [Claude Code](https://docs.anthropic.com/en/docs/claude-code) in a fully isolated container. Claude operates autonomously inside the container while your host system stays protected.

## Files

| File | Purpose |
|---|---|
| `Dockerfile.claude` | Builds an Ubuntu 24.04 image with Node.js 20, Go 1.23, and Claude Code |
| `entrypoint.claude.sh` | Container entrypoint — configures git and launches Claude in autonomous mode |
| `claudocker.sh` | One-command launcher — builds the image and runs the container |

## Quick Start

```bash
chmod +x claudocker.sh
./claudocker.sh /path/to/your/project
```

Pass additional arguments to Claude after the project path:

```bash
./claudocker.sh ~/my-app -p "fix the login bug"
./claudocker.sh ~/my-app --model opus
```

## How the Sandbox Works

```
┌─── Host Machine ──────────────────────────────────┐
│                                                    │
│  ~/.claude/ ──────────┐                            │
│  ~/my-project/ ───┐   │                            │
│                   │   │                            │
│  ┌─── Docker Container ──────────────────────┐    │
│  │                │   │                       │    │
│  │  /workspace  <─┘   │  (your project)       │    │
│  │  ~/.claude   <─────┘  (auth credentials)   │    │
│  │                                            │    │
│  │  Claude Code (autonomous mode)             │    │
│  │  Non-root user: clod (UID 501)             │    │
│  └────────────────────────────────────────────┘    │
│                                                    │
└────────────────────────────────────────────────────┘
```

- **Filesystem isolation** — Claude can only access `/workspace` (your mounted project). The rest of your host filesystem is invisible.
- **Non-root execution** — Runs as user `clod` (UID 501), not root.
- **Ephemeral containers** — The `--rm` flag destroys the container on exit. Nothing persists outside your project directory and `~/.claude/`.
- **Autonomous mode** — The entrypoint runs `claude --dangerously-skip-permissions`, allowing Claude to execute commands without confirmation prompts. The Docker container itself is the safety boundary.

## Auth Persistence

Your `~/.claude/` directory is mounted into the container so authentication carries over between sessions. Log in once on your host and every container run reuses those credentials.

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- An Anthropic API key or Claude Code login (stored in `~/.claude/`)

## Customization

**Remove Go** — If you don't need Go, delete lines 14-17 and 31-32 from `Dockerfile.claude` to reduce the image size.

**Change the UID** — The default UID 501 matches the typical macOS user. If your UID differs, update the `useradd -m -u 501` line in `Dockerfile.claude`:

```bash
# Check your UID
id -u
```

**Add more tools** — Install additional dependencies in the `Dockerfile.claude` `apt-get` block (e.g., Python, Rust, etc.).
