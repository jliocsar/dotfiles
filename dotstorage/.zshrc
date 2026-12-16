# rex's server can start at boot, before niri: its panes then have no WAYLAND_DISPLAY/DISPLAY, so wl-copy,
# wl-paste and claude's image paste fail (12-15 22:3x, Flint). take the live niri socket when it's missing.
if [[ -z "$WAYLAND_DISPLAY" && -n "$XDG_RUNTIME_DIR" ]]; then
  for s in "$XDG_RUNTIME_DIR"/wayland-<->(N=); do export WAYLAND_DISPLAY=${s:t}; break; done
fi
[[ -z "$DISPLAY" && -n "$WAYLAND_DISPLAY" && -S /tmp/.X11-unix/X0 ]] && export DISPLAY=:0

# dotfiles
source $HOME/.dotfiles/zsh/dotfiles.zsh

# secrets
# .zsh_secrets only holds urls + the infisical project id. the actual secrets are
# pulled from infisical into a tmpfs cache (gone on reboot) and re-fetched hourly.
. "$HOME/.zsh_secrets"
if [[ -n "$INFISICAL_PERSONAL_PROJECT_ID" ]]; then
  infisical_cache="${XDG_RUNTIME_DIR:-/tmp}/infisical-personal.env"
  if [[ -z "$(find "$infisical_cache" -mmin -60 2>/dev/null)" ]]; then
    # stdin from /dev/null: an expired session makes infisical start an interactive
    # login that waits on the tty forever, invisible because output is redirected.
    # stderr is kept only to tell why it failed, never printed. the session lives in the
    # login keyring: a shell born before the desktop login unlocks it (rex restores its
    # blocks at boot, before login) fails on the keyring, which is not a logout.
    if infisical_err=$(timeout 10 infisical export --projectId="$INFISICAL_PERSONAL_PROJECT_ID" --env=prod --format=dotenv-export --silent < /dev/null 2>&1 > "$infisical_cache.tmp"); then
      mv "$infisical_cache.tmp" "$infisical_cache"
    else
      rm -f "$infisical_cache.tmp"
      if [[ $infisical_err == *keyring* ]]; then
        echo "infisical: keyring locked (log in to the desktop first, then open a new shell), using stale cache" >&2
      elif [[ $infisical_err == *"No valid login session"* ]]; then
        echo "infisical: logged out (run \`infisical login\`), using stale cache" >&2
      else
        echo "infisical: fetch failed (network or timeout?), using stale cache" >&2
      fi
    fi
    unset infisical_err
  fi
  [[ -f "$infisical_cache" ]] && . "$infisical_cache"
  unset infisical_cache
fi

# go
export PATH="$PATH:/usr/local/go/bin"

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/jliocsar/.local/opt/google-cloud-sdk/path.zsh.inc' ]; then . '/home/jliocsar/.local/opt/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/home/jliocsar/.local/opt/google-cloud-sdk/completion.zsh.inc' ]; then . '/home/jliocsar/.local/opt/google-cloud-sdk/completion.zsh.inc'; fi

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi

# Work
export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$ANDROID_HOME/tools

# Bug squad manager: the /loop orchestrator, with the Slack channel server attached.
# Subshell so MCP_PROTOCOL_NEGOTIATION doesn't leak into the shell. Extra flags go before the prompt.
claude@work:bug-team() {
  (
    export MCP_PROTOCOL_NEGOTIATION=legacy
    claude@work \
      --name bugsquad-master \
      --autocompact 250k \
      --mcp-config "$HOME/.claude-work/skills/bug-squad/channel.mcp.json" \
      --settings "$HOME/.claude-work/skills/bug-squad/manager.settings.json" \
      --dangerously-load-development-channels server:bug-squad-slack \
      "$@" \
      -- "/loop 15m /bug-squad tick"
  )
}

# bun completions
[ -s "/home/jliocsar/.bun/_bun" ] && source "/home/jliocsar/.bun/_bun"

# opencode
export PATH=/home/jliocsar/.opencode/bin:$PATH
