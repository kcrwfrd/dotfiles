#!/bin/bash
# Hyperkey: Caps Lock → Hyper (cmd+opt+ctrl, no shift), launch at login. Values captured from the original machine.
set -euo pipefail
[[ -d /Applications/Hyperkey.app ]] || { echo "Hyperkey not installed; skipping"; exit 0; }

osascript -e 'quit app "Hyperkey"' 2>/dev/null || true
defaults write com.knollsoft.Hyperkey capsLockRemapped -int 2
defaults write com.knollsoft.Hyperkey executeQuickHyperKey -int 1
defaults write com.knollsoft.Hyperkey hyperFlags -int 1835008
defaults write com.knollsoft.Hyperkey keyRemap -int 1
defaults write com.knollsoft.Hyperkey launchOnLogin -int 1
defaults write com.knollsoft.Hyperkey quickHyperKeycode -int 0
open -a Hyperkey
