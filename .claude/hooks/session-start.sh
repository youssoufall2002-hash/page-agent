#!/bin/bash
# SessionStart hook: make the Framer agent available in every remote session.
#
# 1. Ensure a Node.js >= 24 runtime is the default on PATH.
# 2. Run `npx @framer/agent@latest setup`, the mandatory precondition that
#    installs the `framer` skill.
#
# Runs synchronously so the session only starts once these are ready.
set -euo pipefail

# Only act in Claude Code on the web (remote) sessions.
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

# Pick the newest Node >= 24 already present on the system and put it first on
# PATH. NodeSource installs to /usr/bin; the base image may also ship others.
for candidate in /usr/bin /usr/local/bin /opt/node24/bin /opt/node/bin; do
  if "$candidate/node" --version 2>/dev/null | grep -qE '^v(2[4-9]|[3-9][0-9])\.'; then
    export PATH="$candidate:$PATH"
    break
  fi
done

node_major="$( { command -v node >/dev/null 2>&1 && node -p 'process.versions.node.split(".")[0]'; } 2>/dev/null || echo 0 )"

if [ "${node_major:-0}" -lt 24 ]; then
  echo "session-start: Node >= 24 not found (found major '${node_major}')." >&2
  echo "session-start: provision Node 24 in this environment (e.g. NodeSource) so the Framer setup can run." >&2
  exit 1
fi

# Persist Node 24 precedence for the rest of the session.
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$(dirname "$(command -v node)"):\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi

echo "session-start: using Node $(node --version) ($(command -v node))"

# Install the Framer skill for this session.
npx --yes @framer/agent@latest setup
