#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0" 2>/dev/null || echo "$0")")" && pwd)"

# ── Nesting guard ────────────────────────────────────────────────────────────

if [ "${CLAUDOCKER_DEPTH:-0}" -ge 2 ]; then
  echo "ERROR: Max container nesting depth reached (depth=$CLAUDOCKER_DEPTH)."
  echo "A container can spawn one child, but that child cannot spawn another."
  exit 1
fi

# ── Subcommands ────────────────────────���─────────────────────────────────────

case "${1:-}" in
  --list)
    docker ps --filter "name=^claude-" --format "table {{.Names}}\t{{.Status}}\t{{.CreatedAt}}"
    exit 0
    ;;
  --stop)
    shift
    if [ "${1:-}" = "--all" ]; then
      CONTAINERS=$(docker ps -q --filter "name=^claude-")
      if [ -z "$CONTAINERS" ]; then
        echo "No running Claude sessions."
      else
        docker stop $CONTAINERS
        echo "All Claude sessions stopped."
      fi
    elif [ -n "${1:-}" ]; then
      # Accept full name or partial match
      MATCH=$(docker ps --filter "name=$1" --format "{{.Names}}" | head -1)
      if [ -z "$MATCH" ]; then
        echo "No running session matching '$1'."
        exit 1
      fi
      docker stop "$MATCH"
      echo "Stopped $MATCH."
    else
      echo "Usage: claudocker --stop <name>  or  claudocker --stop --all"
      exit 1
    fi
    exit 0
    ;;
  --help)
    echo "Usage:"
    echo "  claudocker <path> [claude args]   Launch a Claude session in <path>"
    echo "  claudocker --list                 List running Claude sessions"
    echo "  claudocker --stop <name>          Stop a specific session (partial match)"
    echo "  claudocker --stop --all           Stop all Claude sessions"
    exit 0
    ;;
esac

# ── Build (only when needed) ─────────────────────────────────────────────────

# Detect host Claude version
HOST_CLAUDE_VERSION=$(claude --version 2>/dev/null | head -1 | awk '{print $1}')
if [ -z "$HOST_CLAUDE_VERSION" ]; then
  echo "WARNING: Could not detect host Claude version — using latest."
  HOST_CLAUDE_VERSION="latest"
fi

# Rebuild when build files change OR host Claude version changes
CHECKSUM_FILE="$SCRIPT_DIR/.build-checksum"
CURRENT_CHECKSUM=$(echo "$HOST_CLAUDE_VERSION" | cat - "$SCRIPT_DIR/Dockerfile.claude" "$SCRIPT_DIR/entrypoint.claude.sh" | shasum -a 256 | cut -d' ' -f1)
PREVIOUS_CHECKSUM=$(cat "$CHECKSUM_FILE" 2>/dev/null || echo "")

if [ "$CURRENT_CHECKSUM" != "$PREVIOUS_CHECKSUM" ] || ! docker image inspect aura-claude &>/dev/null; then
  echo "Building image with Claude $HOST_CLAUDE_VERSION..."
  docker build --build-arg CLAUDE_VERSION="$HOST_CLAUDE_VERSION" -f "$SCRIPT_DIR/Dockerfile.claude" -t aura-claude "$SCRIPT_DIR"
  echo "$CURRENT_CHECKSUM" > "$CHECKSUM_FILE"
else
  echo "Image up to date (Claude $HOST_CLAUDE_VERSION) — skipping build."
fi

# ── Run ─────────��────────────────────────────────────────────────────────────

# Unique container name: project dir + short random suffix
WORKSPACE="$(cd "${1:-.}" 2>/dev/null && pwd || echo "${1:-.}")"
CONTAINER_NAME="claude-$(basename "$WORKSPACE")-$(head -c4 /dev/urandom | xxd -p)"

clear
docker run -it --rm \
  --name "$CONTAINER_NAME" \
  --init \
  -e CLAUDOCKER_DEPTH="${CLAUDOCKER_DEPTH:-0}" \
  -e TERM="${TERM:-xterm-256color}" \
  -v "$WORKSPACE:/workspace" \
  -v ~/.claude:/home/clod/.claude \
  -v ~/.claude.json:/home/clod/.claude.json \
  aura-claude "${@:2}"
