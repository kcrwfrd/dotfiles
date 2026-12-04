#!/bin/bash
# asimov: exclude dependency dirs (node_modules, …) from Time Machine, daily.
# duti: open common text/code files in Zed.
set -euo pipefail
eval "$(/opt/homebrew/bin/brew shellenv)"

brew services start asimov

for ext in md markdown json txt js ts tsx toml; do
  duti -s dev.zed.Zed ".$ext" all
done
