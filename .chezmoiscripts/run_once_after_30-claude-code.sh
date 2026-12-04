#!/bin/bash
# Claude Code via the official native installer (self-updating), not Homebrew.
set -euo pipefail
if command -v claude >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/claude" ]]; then
  echo "Claude Code already installed"
  exit 0
fi
curl -fsSL https://claude.ai/install.sh | bash
