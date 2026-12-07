#!/bin/bash
# Bootstrap a Mac from kcrwfrd/dotfiles.
#
#   curl -fsSL https://raw.githubusercontent.com/kcrwfrd/dotfiles/main/bootstrap.sh | bash
#
# Safe to re-run. Everything lives in main() so `curl | bash` reads the whole script
# before anything runs (otherwise commands reading stdin could swallow the script).
set -euo pipefail

DOTFILES="$HOME/dotfiles"
DOTFILES_S1="$HOME/dotfiles-s1"
REPO="kcrwfrd/dotfiles"
REPO_S1="kcrwfrd/dotfiles-s1"
REPO_EMAIL="kcrwfrd.dev@gmail.com"  # commit author for this repo, on every machine

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

main() {
  # Interactive prompts (sudo, gh auth, chezmoi) need the terminal, not the curl pipe.
  exec </dev/tty

  if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This bootstrap is for macOS only." >&2
    exit 1
  fi

  # 1. Xcode Command Line Tools (git, compilers)
  if ! xcode-select -p >/dev/null 2>&1; then
    say "Installing Xcode Command Line Tools (finish the dialog that pops up)"
    xcode-select --install || true
    until xcode-select -p >/dev/null 2>&1; do sleep 5; done
  fi

  # 2. Homebrew
  if [[ ! -x /opt/homebrew/bin/brew ]]; then
    say "Installing Homebrew (enter your macOS password)"
    # NONINTERACTIVE makes the installer use `sudo -n`, which fails unless sudo is
    # already authenticated, so authenticate first.
    sudo -v
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  eval "$(/opt/homebrew/bin/brew shellenv)"

  # 3. Prerequisites that chezmoi needs while rendering templates, before its own
  #    scripts run (jq: Claude settings merge; keepassxc-cli: s1 secrets).
  say "Installing prerequisites"
  brew install chezmoi git gh jq
  brew list --cask keepassxc >/dev/null 2>&1 || brew install --cask keepassxc

  # 4. chezmoi source + per-machine config (prompts for profile and git email)
  say "Initializing chezmoi"
  if [[ -d "$DOTFILES/.git" ]]; then
    chezmoi init --source "$DOTFILES"
  else
    chezmoi init --source "$DOTFILES" "$REPO"
  fi
  git -C "$DOTFILES" config user.email "$REPO_EMAIL"

  local profile
  profile="$(chezmoi data --format json | jq -r '.profile')"

  # 5. s1: private work repo + KeePassXC database
  if [[ "$profile" == "s1" ]]; then
    if ! gh auth status >/dev/null 2>&1; then
      say "Authenticating gh (needed to clone $REPO_S1)"
      gh auth login
    fi

    if [[ ! -d "$DOTFILES_S1/.git" ]]; then
      say "Cloning $REPO_S1"
      gh repo clone "$REPO_S1" "$DOTFILES_S1"
    fi

    local kdbx
    kdbx="$(chezmoi data --format json | jq -r '.keepassxcDatabase')"
    until [[ -f "$kdbx" ]]; do
      brctl download "$kdbx" >/dev/null 2>&1 || true  # nudge iCloud to download it
      say "Waiting for KeePassXC database: $kdbx"
      read -r -p "Make sure iCloud Drive has synced it, then press Enter to check again (Ctrl-C to abort) "
    done
  fi

  # 6. Apply: dotfiles, packages, macOS defaults, Claude Code, Node, …
  say "Applying dotfiles (this installs a lot; you may be asked for your password)"
  chezmoi apply

  say "Done. Open a new terminal. Re-run \`chezmoi apply\` after finishing the checklist above."
}

main "$@"
