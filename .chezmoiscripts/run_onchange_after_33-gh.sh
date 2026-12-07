#!/bin/bash
# gh extensions + agent skills. Re-runs when this file changes; 00-gh-auth logs in first.
# Keep skills current with `gh skill update`.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

if ! gh auth status >/dev/null 2>&1; then
  echo "error: gh not authenticated; run \`gh auth login\`, then \`chezmoi apply\` to retry" >&2
  exit 1
fi

# gh-stack: stacked PRs (`gh stack`) and its Claude Code skill
grep -q 'github/gh-stack' <<<"$(gh extension list)" || gh extension install github/gh-stack
grep -q '^gh-stack' <<<"$(gh skill list 2>/dev/null)" ||
  gh skill install github/gh-stack gh-stack --agent claude-code --scope user
