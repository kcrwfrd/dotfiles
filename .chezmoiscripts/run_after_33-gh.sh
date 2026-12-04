#!/bin/bash
# gh extensions + agent skills. Idempotent; runs on every apply so it catches up once
# gh is authenticated. Keep skills current with `gh skill update`.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

if ! gh auth status >/dev/null 2>&1; then
  echo "gh not authenticated; skipping gh extensions/skills (run \`gh auth login\`, then \`chezmoi apply\`)"
  exit 0
fi

# gh-stack: stacked PRs (`gh stack`) and its Claude Code skill
grep -q 'github/gh-stack' <<<"$(gh extension list)" || gh extension install github/gh-stack
grep -q '^gh-stack' <<<"$(gh skill list 2>/dev/null)" ||
  gh skill install github/gh-stack gh-stack --agent claude-code --scope user
