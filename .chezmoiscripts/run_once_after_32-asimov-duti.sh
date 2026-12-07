#!/bin/bash
# asimov: exclude dependency dirs (node_modules, …) from Time Machine, daily.
# duti: open common text/code files in Zed.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

if [[ "$(brew services info asimov --json | jq -r '.[0].loaded')" != "true" ]]; then
  brew services start asimov
fi

# macOS asks to confirm each default-app change, so only touch extensions that aren't
# already Zed's; that keeps re-runs prompt-free. Try them all, then fail so chezmoi retries.
failed=()
for ext in md markdown json txt js ts tsx toml; do
  [[ "$(duti -x "$ext" 2>/dev/null | sed -n 3p || true)" == dev.zed.Zed ]] && continue
  duti -s dev.zed.Zed ".$ext" all || failed+=("$ext")
done
if (( ${#failed[@]} )); then
  echo "error: couldn't make Zed the default for: ${failed[*]}; re-run \`chezmoi apply\` to retry" >&2
  exit 1
fi
