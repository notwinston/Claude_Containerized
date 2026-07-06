# Claudocker Commands

Containerized Claude Code running Opus 4.6 with max effort, authenticated via your Max subscription OAuth token. No browser login required.

## Setup

### Option A: Run from anywhere (recommended)

Symlink the script into your PATH once:

```bash
ln -sf /Users/winstonthov/Documents/Knowledge_Base/Personal/Projects/Claude_Agents/Personal/Claude_Docker/claudocker.sh /usr/local/bin/claudocker
```

Then use it from any directory:

```bash
claudocker .                    # current directory as workspace
claudocker ~/Projects/my-app    # specify a project path
```

### Option B: Copy into a project

Copy these three files into your project root:

- `Dockerfile.claude`
- `entrypoint.claude.sh`
- `claudocker.sh`

Then run from that directory:

```bash
./claudocker.sh .
```

## Commands

### Launch a session

```bash
claudocker <path> [claude args]
```

- `<path>` — project directory to mount as `/workspace` (use `.` for current dir)
- `[claude args]` — optional arguments forwarded to `claude` (e.g. `-p "do something"`)

Examples:

```bash
claudocker .                            # interactive session in current dir
claudocker ~/my-project                 # interactive session in specific dir
claudocker . -p "explain this codebase" # non-interactive, run a prompt
```

### List running sessions

```bash
claudocker --list
```

Shows all running Claude containers with name, status, and start time.

### Stop a session

```bash
claudocker --stop <name>    # stop by name (partial match supported)
claudocker --stop --all     # stop all running Claude sessions
```

Examples:

```bash
claudocker --stop claude-my-app-a3f1    # exact name
claudocker --stop my-app                # matches first container with "my-app"
claudocker --stop --all                 # kill everything
```

### Attach to a running session

Use docker directly:

```bash
docker exec -it <container-name> bash
```

Get the container name from `claudocker --list`.

### Help

```bash
claudocker --help
```

## Multiple Instances

Each launch creates a uniquely named container (`claude-<project>-<id>`), so you can run:

- Multiple sessions on different projects
- Multiple sessions on the same project
- Any combination — no conflicts

## Auto-Rebuild

The image only rebuilds when:

- `Dockerfile.claude` or `entrypoint.claude.sh` changes
- Your host Claude Code version updates
- The `aura-claude` Docker image is missing

No rebuild on normal launches — starts instantly.

## Container Nesting Rules

**CRITICAL: Maximum container depth is 2.** A host (depth 0) can spawn a container (depth 1), and that container can spawn one child (depth 2). The child at depth 2 CANNOT spawn another. This is enforced at the script level — `claudocker` will refuse to run at depth 2+.

```
Host (depth 0)  →  Container (depth 1)  →  Child container (depth 2)  →  BLOCKED
```

Rules for Claude operating inside a container:

1. **You may spawn ONE layer of child containers** if needed for your task. No deeper.
2. **Track every container you spawn.** Maintain a list of container names you created during the session.
3. **Kill child containers when their task is done.** Run `docker stop <name>` for each child you created. Never leave orphans.
4. **If you need parallel work at the same depth, use Claude's built-in Agent tool** — not additional containers.

### Child Container Tracking

If Claude on the **host** spawns containers (e.g. for build/test purposes, NOT nested Claude sessions):

1. **Track every container you create.** Maintain a list of container names/IDs you have launched during the session.
2. **Kill child containers when done.** When the task that required the container is complete, run `docker stop <name> && docker rm <name>` for each child container you created.
3. **Never leave orphaned containers.** Before your session ends, verify all child containers you spawned have been stopped and removed.

### How to detect if you are inside a container

The entrypoint sets the workspace to `/workspace`. If your `cwd` is `/workspace` and `/.dockerenv` exists, you are inside a container — do not nest.

## Container Defaults

| Setting       | Value                  |
|---------------|------------------------|
| Model         | `claude-opus-4-7[1m]` (1M context)  |
| Effort        | `max`                  |
| Permissions   | `--dangerously-skip-permissions` |
| Auto-updates  | Disabled (pinned to host version) |
| Auth          | Max subscription OAuth |

## Overriding Git Identity

The container defaults to `notwinston / winstonthov@gmail.com` for commits. Override per-session:

```bash
GIT_AUTHOR_NAME="other" GIT_AUTHOR_EMAIL="other@example.com" claudocker .
```

## Files

| File                  | Purpose                                    |
|-----------------------|--------------------------------------------|
| `Dockerfile.claude`   | Image definition (Ubuntu, Node, Go, Claude)|
| `entrypoint.claude.sh`| Runtime setup (auth, git, env vars)        |
| `claudocker.sh`       | Launch script (build, run, manage)         |
| `.build-checksum`     | Auto-generated, tracks rebuild state       |
| `.dockerignore`       | Keeps junk out of Docker build context     |
| `.gitignore`          | Keeps junk out of version control          |
