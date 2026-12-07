#!/bin/bash
# macOS defaults captured from the original machine. Re-runs when this file changes.
set -euo pipefail

# Appearance: Dark. The default alone only takes effect at next login; System Events
# switches it live (first run asks for Automation permission — harmless if denied).
defaults write NSGlobalDomain AppleInterfaceStyle -string Dark
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true' 2>/dev/null || true
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Keyboard → Keyboard navigation: Tab moves focus between all controls
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2

# Keyboard Shortcuts → Windows (symbolic hotkeys; parameters = char, keycode, modifier flags)
hotkey() { # id char keycode flags
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" \
    "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>$2</integer><integer>$3</integer><integer>$4</integer></array><key>type</key><string>standard</string></dict></dict>"
}
hotkey 237 102 3 1835008       # General: Fill            Hyper+F (⌃⌥⌘F)
hotkey 240 65535 123 10223616  # Halves: Tile Left Half   Hyper+← (⌃⌥⌘←)
hotkey 241 65535 124 10223616  # Halves: Tile Right Half  Hyper+→ (⌃⌥⌘→)
# Apply hotkey changes without logging out
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u 2>/dev/null || true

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
