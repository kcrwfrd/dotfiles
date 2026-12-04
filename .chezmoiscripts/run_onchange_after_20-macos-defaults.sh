#!/bin/bash
# macOS defaults captured from the original machine. Re-runs when this file changes.
set -euo pipefail

# Appearance
defaults write NSGlobalDomain AppleInterfaceStyle -string Dark
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Dock: autohide, on the right, small, don't rearrange Spaces by recent use
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 34
defaults write com.apple.dock orientation -string right
defaults write com.apple.dock mru-spaces -bool false
# Hot corner: bottom-right → Quick Note (14)
defaults write com.apple.dock wvous-br-corner -int 14

# Finder: path bar, list view
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv

# Clicking the wallpaper shows the desktop only in Stage Manager
defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -bool false

killall Dock Finder 2>/dev/null || true
