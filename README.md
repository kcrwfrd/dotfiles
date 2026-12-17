# dotfiles

Bootstraps a Mac into my dev environment with [chezmoi](https://chezmoi.io) and Homebrew.
It's a **starting point**, not a straitjacket: machines are expected to drift, and the
setup avoids clobbering local changes (see [File ownership](#file-ownership)).

The pre-2026 bash/yabai/skhd setup lives on the [`legacy`](https://github.com/kcrwfrd/dotfiles/tree/legacy) branch.

## Before you start

- Log in as an **admin** user (Homebrew and some casks need `sudo`).
- **s1**: sign in to the work Apple ID with iCloud Drive on, so `passwords.kdbx` can sync.
  Have the KeePassXC master password ready.
- Have GitHub login handy (`gh auth login` runs in the browser). Bootstrap logs in first
  and offers to create an SSH key; any later `chezmoi apply` on a machine that isn't logged
  in asks again.
- Expect it to take a while: it installs Xcode CLT, Homebrew and every package. Stay nearby
  for password prompts (sudo for some casks, KeePassXC).

## Quick start

```sh
curl -fsSL https://raw.githubusercontent.com/kcrwfrd/dotfiles/main/bootstrap.sh | bash
```

[`bootstrap.sh`](bootstrap.sh) installs the Xcode CLT, Homebrew and a few prerequisites, then:

1. `gh auth login --git-protocol ssh`: say yes when it offers to generate an SSH key (or
   upload an existing one) and add it to your GitHub account. Bootstrap then adds the key
   to the SSH agent with its passphrase saved in Keychain.
2. `chezmoi init` clones this repo to `~/dotfiles` over SSH (HTTPS if SSH isn't working)
   and asks for:
   - **profile**: `s1` (System1/MapQuest work Mac) or `personal`
   - **git email** for this machine
   - (s1) the **KeePassXC database** path (defaults to `passwords.kdbx` in iCloud Drive)
3. On `s1`: clones the private
   [`kcrwfrd/dotfiles-s1`](https://github.com/kcrwfrd/dotfiles-s1) to `~/dotfiles-s1`, and
   waits for the KeePassXC database to sync from iCloud.
4. `chezmoi apply` writes the dotfiles and runs the setup scripts: Homebrew packages,
   macOS defaults, Hyperkey, Claude Code (native installer), Node LTS via fnm, asimov,
   duti, gh extensions/skills, and then prints a checklist of the manual steps
   (Accessibility permissions, logins, …).

**If something fails** (a download stalls, a cask install fails): run `chezmoi apply` again.
Failed steps are retried, finished ones are skipped. Re-running `bootstrap.sh` is also safe.
On a later quiet run, no output means everything is already in sync.

## What's managed

| Target | Source | Ownership |
|---|---|---|
| `~/.zshrc` (oh-my-zsh + pure + fnm + fzf + worktrunk) | `dot_zshrc.tmpl` | synced |
| `~/.zprofile` | `dot_zprofile` | synced |
| `~/.gitconfig` (delta, aliases) | `dot_gitconfig.tmpl` | synced |
| `~/.config/git/ignore` | `dot_config/git/private_ignore` | synced |
| `~/.ssh/config` (no keys) | `private_dot_ssh/config` | synced |
| `~/.hammerspoon/init.lua` (hyper+N moves window to Space N) | `dot_hammerspoon/` | synced |
| `~/.config/ghostty/config` | `dot_config/ghostty/config` | synced |
| `~/.config/zed/settings.json`, `keymap.json` | `dot_config/zed/` | synced |
| `~/.config/gh/config.yml` | `dot_config/gh/create_private_config.yml` | seed-once |
| `~/.config/worktrunk/config.toml` | `dot_config/worktrunk/create_config.toml.tmpl` | seed-once |
| `~/.local/bin/wt-clone` (`wt clone owner/repo`: clone into worktrunk's [bare layout](https://worktrunk.dev/tips-patterns/#bare-repository-layout)) | `dot_local/bin/executable_wt-clone` | synced |
| `~/.claude/settings.json` | `dot_claude/modify_settings.json.tmpl` | merge (on-disk wins) |
| `~/iCloud` → iCloud Drive (`~/Library/Mobile Documents/com~apple~CloudDocs`) | `symlink_iCloud.tmpl` | synced |
| `~/.oh-my-zsh` | `.chezmoiexternal.toml` (git clone, pulled weekly) | external |
| s1: `~/.npmrc`, `~/.aws/config`, bedrock toggle | stubs that include from `~/dotfiles-s1` | see below |

Packages: [`.chezmoidata/packages.yaml`](.chezmoidata/packages.yaml) (`common` + per-profile).
macOS defaults (incl. Hyper+F / Hyper+←→ window tiling): [`.chezmoiscripts/run_onchange_after_20-macos-defaults.sh`](.chezmoiscripts/run_onchange_after_20-macos-defaults.sh).
Hyper is Caps Lock → ⌃⌥⌘ (no Shift) via Hyperkey: [`.chezmoiscripts/run_onchange_after_21-hyperkey.sh`](.chezmoiscripts/run_onchange_after_21-hyperkey.sh).

Machine-local escape hatches (never managed): `~/.zshrc.local`, `~/.gitconfig.local`.

## File ownership

- **synced**: the repo is the source of truth. `chezmoi apply` warns before overwriting a file
  you changed locally. Pull local edits back into the repo:
  - plain files (Ghostty, Hammerspoon, git ignore, Zed keymap): `chezmoi re-add`
  - templates (`.zshrc`, `.gitconfig`, Zed `settings.json`): `chezmoi merge <target>`, or
    edit the source directly with `chezmoi edit <target>`
- **seed-once** (`create_` prefix): written only if the file doesn't exist yet. After that the
  machine owns it. Copy changes back into the repo by hand if you want new machines to get them.
- **merge** (Claude Code settings): Claude rewrites `~/.claude/settings.json` itself, so a
  modify script fills in managed keys that are **missing** and never overrides values on disk.
  `permissions.allow` is unioned. To opt out of a managed key on one machine, set it to a
  different value (e.g. a plugin to `false`) rather than deleting it, because deleted keys
  get filled back in.

## Day-to-day

```sh
chezmoi diff              # what would change
chezmoi apply             # apply it
chezmoi update            # git pull + apply
chezmoi cd                # shell in ~/dotfiles
git -C ~/dotfiles-s1 pull # (s1) then `chezmoi apply`
```

- **New package**: add it to `packages.yaml` and apply. `brew bundle` never uninstalls, so
  removing an entry only stops new machines from getting it.
- **New dotfile**: `chezmoi add ~/.config/foo/config` (use `--template` if it differs per profile).

## Profiles and the private s1 repo

Profile-specific bits are gated with `{{ if eq .profile "s1" }}` in templates and in
[`.chezmoiignore`](.chezmoiignore). Anything MapQuest-specific lives in the private
`~/dotfiles-s1` repo, which is **not** a chezmoi source. Templates here pull files from
it with `includeTemplate "s1-include"` ([`.chezmoitemplates/s1-include`](.chezmoitemplates/s1-include)),
and fail with a clear error if it hasn't been cloned.

## Secrets

Never committed. On `s1` they come from KeePassXC at apply time. For example,
`~/dotfiles-s1/npmrc.tmpl` uses `{{ (keepassxc "mapquest-npm-github-token").Password }}`, so
`chezmoi apply` asks for the database password once per run. The `.kdbx` lives in iCloud
Drive (`~/iCloud/passwords.kdbx`), so it syncs to new machines on its own.
