# bedrock — toggle Claude Code between Amazon Bedrock and claude.ai subscription.
#
# Must be sourced (a child process can't modify this shell's environment):
#   source ~/.config/zsh/bedrock.zsh    # done by ~/.zshrc on s1 machines
#
# Scopes:
#   (default)      current shell only
#   -g|--global    default for new shells (state file sourced at startup)
#   --settings     ~/.claude/settings.json env block — affects ALL launch
#                  methods and OVERRIDES shell env while present (verified:
#                  settings.json env values beat shell exports)

_BEDROCK_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/claude-bedrock"
_BEDROCK_PROFILE_FILE="$_BEDROCK_CONFIG_DIR/profile.env"
_BEDROCK_STATE_FILE="$_BEDROCK_CONFIG_DIR/state"
_BEDROCK_SETTINGS_FILE="$HOME/.claude/settings.json"

_BEDROCK_KEYS=(
  CLAUDE_CODE_USE_BEDROCK
  CLAUDE_CODE_USE_MANTLE
  AWS_PROFILE
  AWS_REGION
  ANTHROPIC_DEFAULT_SONNET_MODEL
  ANTHROPIC_DEFAULT_OPUS_MODEL
  ANTHROPIC_DEFAULT_FABLE_MODEL
  ANTHROPIC_DEFAULT_HAIKU_MODEL
)

# AWS_PROFILE / AWS_REGION stay exported on shell-scope "off": they don't
# affect Claude Code's provider selection and other tools (aws CLI) use them.
_BEDROCK_UNSET_KEYS=(
  CLAUDE_CODE_USE_BEDROCK
  CLAUDE_CODE_USE_MANTLE
  ANTHROPIC_DEFAULT_SONNET_MODEL
  ANTHROPIC_DEFAULT_OPUS_MODEL
  ANTHROPIC_DEFAULT_FABLE_MODEL
  ANTHROPIC_DEFAULT_HAIKU_MODEL
)

_bedrock_shell_on() {
  if [[ ! -r "$_BEDROCK_PROFILE_FILE" ]]; then
    echo "bedrock: profile not found: $_BEDROCK_PROFILE_FILE" >&2
    return 1
  fi
  source "$_BEDROCK_PROFILE_FILE"
}

_bedrock_shell_off() {
  unset "${_BEDROCK_UNSET_KEYS[@]}"
}

# _bedrock_settings_write on|off — add/remove the managed keys in settings.json
_bedrock_settings_write() {
  local mode="$1" tmp
  if ! jq empty "$_BEDROCK_SETTINGS_FILE" 2>/dev/null; then
    echo "bedrock: $_BEDROCK_SETTINGS_FILE is missing or not valid JSON — aborting, nothing written" >&2
    return 1
  fi
  cp "$_BEDROCK_SETTINGS_FILE" "$_BEDROCK_SETTINGS_FILE.bak" || return 1
  tmp="$_BEDROCK_SETTINGS_FILE.tmp.$$"

  if [[ "$mode" == "on" ]]; then
    local env_json
    env_json=$(
      source "$_BEDROCK_PROFILE_FILE" || exit 1
      jq -n 'env | {CLAUDE_CODE_USE_BEDROCK, CLAUDE_CODE_USE_MANTLE,
                    AWS_PROFILE, AWS_REGION,
                    ANTHROPIC_DEFAULT_SONNET_MODEL, ANTHROPIC_DEFAULT_OPUS_MODEL,
                    ANTHROPIC_DEFAULT_FABLE_MODEL, ANTHROPIC_DEFAULT_HAIKU_MODEL}'
    ) || { echo "bedrock: could not read $_BEDROCK_PROFILE_FILE" >&2; return 1 }
    jq --argjson add "$env_json" '.env = ((.env // {}) + $add)' \
      "$_BEDROCK_SETTINGS_FILE" > "$tmp"
  else
    local keys_json
    keys_json=$(printf '%s\n' "${_BEDROCK_KEYS[@]}" | jq -R . | jq -sc .)
    jq --argjson keys "$keys_json" \
      '.env |= (if . == null then . else with_entries(select(.key as $k | ($keys | index($k)) | not)) end)' \
      "$_BEDROCK_SETTINGS_FILE" > "$tmp"
  fi

  if ! jq empty "$tmp" 2>/dev/null; then
    echo "bedrock: produced invalid JSON — aborting, settings.json untouched" >&2
    rm -f "$tmp"
    return 1
  fi
  mv "$tmp" "$_BEDROCK_SETTINGS_FILE"
}

_bedrock_status() {
  local settings_state="off" global_state="off" shell_state="off"

  if jq -e '.env.CLAUDE_CODE_USE_BEDROCK == "1"' "$_BEDROCK_SETTINGS_FILE" >/dev/null 2>&1; then
    settings_state="on"
  fi
  [[ -r "$_BEDROCK_STATE_FILE" && "$(<"$_BEDROCK_STATE_FILE")" == "on" ]] && global_state="on"
  [[ "$CLAUDE_CODE_USE_BEDROCK" == "1" ]] && shell_state="on"

  echo "settings.json:  $settings_state$( [[ $settings_state == on ]] && echo '  (overrides shell/global for ALL sessions)' )"
  echo "global default: $global_state  (new shells)"
  echo "this shell:     $shell_state"
  if [[ "$settings_state" == "on" || "$shell_state" == "on" ]]; then
    echo "→ effective here: ON  (Bedrock)"
  else
    echo "→ effective here: OFF (claude.ai subscription)"
  fi
}

bedrock() {
  local action="" scope_global=0 scope_settings=0 arg
  for arg in "$@"; do
    case "$arg" in
      on|off|status) action="$arg" ;;
      -g|--global)   scope_global=1 ;;
      --settings)    scope_settings=1 ;;
      -h|--help)
        cat <<'EOF'
bedrock — toggle Claude Code between Amazon Bedrock and claude.ai subscription

usage: bedrock [on|off|status] [-g|--global] [--settings]

  (no args)      toggle Bedrock for the current shell
  on / off       set state explicitly
  status         show state of all scopes
  -g, --global   also persist as the default for new shells
  --settings     also add/remove the Bedrock env keys in ~/.claude/settings.json
                 (affects ALL launch methods, incl. desktop/IDE; while ON there
                 it overrides the shell and global scopes)

Changes take effect on the next `claude` session. When off, Claude Code uses
your claude.ai login (run /login once if you haven't authenticated).
EOF
        return 0 ;;
      *) echo "bedrock: unknown argument: $arg (try --help)" >&2; return 1 ;;
    esac
  done

  if [[ "$action" == "status" ]]; then
    _bedrock_status
    return
  fi

  if [[ -z "$action" ]]; then
    if [[ "$CLAUDE_CODE_USE_BEDROCK" == "1" ]]; then action="off"; else action="on"; fi
  fi

  if [[ "$action" == "on" ]]; then
    _bedrock_shell_on || return 1
  else
    _bedrock_shell_off
  fi

  if (( scope_global )); then
    mkdir -p "$_BEDROCK_CONFIG_DIR"
    echo "$action" > "$_BEDROCK_STATE_FILE"
  fi

  if (( scope_settings )); then
    _bedrock_settings_write "$action" || return 1
  fi

  local scopes="this shell"
  (( scope_global ))   && scopes+=", new shells"
  (( scope_settings )) && scopes+=", settings.json (all launch methods)"
  echo "bedrock: $action  [$scopes]"
  echo "takes effect on the next claude session$( [[ $action == off ]] && echo "; uses claude.ai login (run /login once if needed)" )"
}

# Shell startup: enforce the global default (source profile when on, unset
# when off — new shells follow the default even if the parent had vars set).
if [[ -r "$_BEDROCK_STATE_FILE" && "$(<"$_BEDROCK_STATE_FILE")" == "off" ]]; then
  _bedrock_shell_off
elif [[ -r "$_BEDROCK_PROFILE_FILE" ]]; then
  source "$_BEDROCK_PROFILE_FILE"
fi

alias bed=bedrock
