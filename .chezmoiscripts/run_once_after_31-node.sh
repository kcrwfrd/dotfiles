#!/bin/bash
# Node LTS via fnm as the default version, unless this machine already has a default.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"
eval "$(fnm env --shell bash)"

if grep -q ' default' <<<"$(fnm list)"; then
  echo "fnm default already set; leaving it alone"
else
  lts="$(fnm ls-remote --lts | tail -1 | awk '{print $1}')"
  fnm install "$lts"
  fnm default "$lts"
fi

fnm use default
# Corepack is no longer bundled with newer Node releases; enable it only if present.
if command -v corepack >/dev/null 2>&1; then
  corepack enable
fi
