#!/bin/bash
# asimov: exclude dependency dirs (node_modules, …) from Time Machine, daily.
# duti: open common text/code files in Zed.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

if [[ "$(brew services info asimov --json | jq -r '.[0].loaded')" != "true" ]]; then
  brew services start asimov
fi

for ext in md markdown json txt js ts tsx toml; do
  duti -s dev.zed.Zed ".$ext" all
done
