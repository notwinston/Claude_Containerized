#!/bin/bash
set -e

# Increment container depth — host starts at 0, first container is 1, child is 2 (max)
export CLAUDOCKER_DEPTH=$(( ${CLAUDOCKER_DEPTH:-0} + 1 ))

# Mark mounted volume as safe for git
git config --global --add safe.directory /workspace

# Attribute commits to host user (override with GIT_AUTHOR_NAME / GIT_AUTHOR_EMAIL)
git config --global user.name  "${GIT_AUTHOR_NAME:-notwinston}"
git config --global user.email "${GIT_AUTHOR_EMAIL:-winstonthov@gmail.com}"

# Default to max effort (deepest reasoning, Opus only)
export CLAUDE_CODE_EFFORT_LEVEL=max

# Disable auto-updates inside container — version is pinned by the Docker image
export CLAUDE_CODE_SKIP_AUTO_UPDATE=1

# Let Claude Code read credentials directly from the mounted ~/.claude/.credentials.json
# so it can handle token refresh automatically (env vars freeze the token at startup).

exec claude --dangerously-skip-permissions --model claude-opus-4-6 "$@"
