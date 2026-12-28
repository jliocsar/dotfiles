# Sourced from ~/.zshrc. Everything custom lives here.
# home-manager's session variables (ZSH_CACHE_DIR, ...), once nix's home is switched on; until then the file
# doesn't exist and this does nothing.
[[ -r "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]] && source "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
# Env
export ZSH="$HOME/.oh-my-zsh"
export EDITOR="nvim"

# Theme
ZSH_THEME="lambda"

# Plugins
plugins=(git fzf mise)

# zinit
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME/.git" ]; then
  mkdir -p "$(dirname "$ZINIT_HOME")"
  git clone --quiet https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "$ZINIT_HOME/zinit.zsh"

# oh-my-zsh
source $ZSH/oh-my-zsh.sh

# zoxide
if command -v zoxide >/dev/null; then
  eval "$(zoxide init zsh)"
fi

# bun completions
if [ -s "$HOME/.bun/_bun" ]; then
  source "$HOME/.bun/_bun"
fi

# fzf
if [ -f ~/.fzf.zsh ]; then
  source ~/.fzf.zsh
fi

## zinit plugins
if command -v zinit >/dev/null; then
  zinit ice depth=1
  zinit light jeffreytse/zsh-vi-mode
  zinit light zdharma-continuum/fast-syntax-highlighting
  zinit light zsh-users/zsh-autosuggestions
  zinit light zsh-users/zsh-completions
fi

## aliases
### misc
alias n="nvim"
alias .f="dotfiles"
alias breathe="go clean -cache && pnpm store prune && uv cache clean && docker builder prune -af && sudo apt clean"

### git
alias gsl='git switch -'

### neovim
alias nvim:cfg="nvim ~/.config/nvim"

### apt + mise tools, then the app tasks (mise run system:update)
# One sudo prompt: the apt steps prime it, system:update reuses it and keeps it warm. The app tasks run even
# if a step before them failed; it returns the first failure.
unalias update 2>/dev/null
update() {
  local rc=0
  sudo apt update -y && sudo apt upgrade -y && sudo apt autoremove -y && sudo apt autoclean -y &&
    mise self-update -y && mise upgrade &&
    { ! systemctl --user -q is-active plannotator-inbox || systemctl --user restart plannotator-inbox; } || rc=$?
  local apps=0
  (cd ~ && mise run system:update) || apps=$?
  ((rc)) || rc=$apps
  local logs=(~/.cache/update-system/*.log(N.om))
  echo "[update] log: ${logs[1]:-none}"
  return $rc
}

### dotfiles
alias __assert_dotfiles="if [[ ! -d $HOME/.dotfiles ]]; then echo '~/.dotfiles not found'; return 1; fi"
alias dotfiles="__assert_dotfiles && $HOME/.dotfiles/dotfiles.pl"

### claude
alias _claude="claude"

dotfiles_custom_claude() {
  local system_prompt="$(cat $HOME/.dotfiles/claude/SYSTEM_PROMPT.md)" extra
  for extra in $CLAUDE_PROMPT_EXTRA; do
    system_prompt+=$'\n\n'"$(cat $extra)"
  done

  # CLAUDE_CONFIG_DIR is only set by the claude@<profile> wrappers below.
  if [[ -n $CLAUDE_CONFIG_DIR ]]; then
    system_prompt+=$'\n'"$(cat $HOME/.dotfiles/claude/WORK_SYSTEM_PROMPT.md)"
  fi

  local disallowed_tools=("Artifact" "NotebookEdit" "ScheduleWakeup" "PushNotification" "AskUserQuestion" "WebFetch" "RemoteTrigger" "DesignSync" "EnterPlanMode" "ExitPlanMode" "ReportFindings" "SendFeedback")

  _claude \
    --enable-auto-mode \
    --allow-dangerously-skip-permissions \
    --permission-mode auto \
    --model opus \
    --effort high \
    --disallowed-tools ${disallowed_tools[@]} \
    --system-prompt "$system_prompt" \
    "$@"
}

alias claude="dotfiles_custom_claude"
alias claude:ralph="$HOME/.dotfiles/claude/ralph.sh"

# claude@<name> for each entry: name -> its CLAUDE_CONFIG_DIR
typeset -A CLAUDE_PROFILES=()
# files added to the end of the system prompt
typeset -a CLAUDE_PROMPT_EXTRA=()

# A private repo can add to this shell (profiles, prompt files, aliases, wrappers): link it at ~/.dotfiles-private.
# Its init.zsh runs here, after the functions above and before the claude@<name> ones are made. No link, no-op.
if [[ -r $HOME/.dotfiles-private/init.zsh ]]; then
  source $HOME/.dotfiles-private/init.zsh
fi

for _claude_profile in ${(k)CLAUDE_PROFILES}; do
  _claude_dir=${CLAUDE_PROFILES[$_claude_profile]}

  eval "claude@${_claude_profile}() { CLAUDE_CONFIG_DIR=$_claude_dir dotfiles_custom_claude \"\$@\"; }"

  for _claude_variant in ${(k)functions[(I)claude:*]}; do
    eval "claude@${_claude_profile}:${_claude_variant#claude:}() { CLAUDE_CONFIG_DIR=$_claude_dir ${_claude_variant} \"\$@\"; }"
  done
done

unset _claude_profile _claude_dir _claude_variant

alias claude:usage="claude -p '/usage'"

alias c="claude"
alias cm="cd ~/.dotfiles && claude && cd -"

## functions
ginit() {
    local repo=${1:=$(basename "$PWD")}

    g init
    ga .
    gb -M main
    gcmsg 'source files'
    gh repo create jliocsar/$1 --private --source=. --push
}

bak() {
    cp $1 $1.bak
}

setup() {
  __assert_dotfiles
  $HOME/.dotfiles/setup.sh $@
}
