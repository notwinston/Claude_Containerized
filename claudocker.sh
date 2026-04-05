#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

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

# Run — mounts workspace, .claude dir (plugins/settings), and .claude.json (onboarding state)
# Stop any previous session so --name doesn't conflict
docker rm -f claude-session 2>/dev/null || true

docker run -it --rm \
  --name claude-session \
  -v "${1:-.}:/workspace" \
  -v ~/.claude:/home/clod/.claude \
  -v ~/.claude.json:/home/clod/.claude.json \
  aura-claude "${@:2}"
