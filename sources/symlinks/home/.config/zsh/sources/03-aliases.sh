# I'm lazy
alias c="clear"
alias v="nvim"
alias fd="fd --follow --no-ignore --hidden"

# Easier navigation
alias ..='cd ..'
alias 2..='cd ../..'
alias 3..='cd ../../..'
alias 4..='cd ../../../..'
alias 5..='cd ../../../../..'
alias -- -="cd -" # previous working directory

# Shell
alias reload="source ~/.zshrc && echo 'Shell config reloaded from ~/.zshrc'"

# Sane defaults for built-ins (verbose and interactive)
alias cp='cp -iv'
alias mv='mv -iv'
alias rm='rm -iv'
alias grep="grep -i --color=auto"
alias mkdir="mkdir -p"
mkcd() {
  mkdir -p -- "$1" && cd -- "$1"
}

# Setup partial parameters
alias lazygit="lazygit --use-config-dir=$HOME/.config/lazygit"
alias lg="lazygit"
alias pdf-slicer="uv run $HOME/.local/bin/_pdf_slicer.py"
alias dup-scout="uv run $HOME/.local/bin/_dup_scout.py"
alias ff='command-picker "${HOME}/.local/bin/data/task/favorites.yml"'

# Shortcuts
alias tree="eza --tree"
alias ls="eza --all --width=1"
alias ll="ls --long --group --header --grid --git"
alias llt="ls --tree --level=2"
alias -- +x="chmod +x"

# Dev Tools
alias pn="pnpm"
alias pnd="pnpm dlx"

# Terminal
function get-term-colors() {
  reset="\033[39m\\033[49m"

  echo "$reset \nBackground colors:\n"
  for i in {0..255}; do
    printf '\e[48;5;%dm%3d ' $i $i
    (((i + 3) % 18)) || printf '\e[0m\n'
  done

  echo "$reset \n\nForeground colors:\n"
  for i in {0..255}; do
    printf '\e[38;5;%dm%3d ' $i $i
    (((i + 3) % 18)) || printf '\e[0m\n'
  done
}

# Yazi
alias yy="yazi"
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  command yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd <"$tmp"
  [ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

# Download file and save it with the name of the remote file in the current working directory
# Usage: get <URL>
alias get="curl -O -L"

# Atuin Script Run
alias asr="atuin script run"

# pi-mono
alias pif='clear && pi --model "openai-codex/gpt-5.6-luna" --thinking high "$@"'
alias pim='clear && pi --model "openai-codex/gpt-5.6-sol" --thinking low "$@"'
alias pis='clear && pi --model "openai-codex/gpt-5.6-sol" --thinking high "$@"'

# herdr
hrd() {
  local session="${1:-default}"
  herdr-workspaces.py "$session" "$HOME/herdr-default-workspaces.txt"
}

# worktrunk
alias wsc="wt switch --create"
#  commit all changes
wcm() {
  wt step commit "$@"
}
#  commit staged changes
wcms() {
  wt step commit --stage=none "$@"
}
alias ws="wt switch --branches --config-set \"switch.picker.preview=false\" --config-set \"list.columns=['branch', 'ahead-behind', 'branch-diff',  'working-diff', 'age', 'commit', 'message']\""
alias wl="wt list --config-set \"list.columns=['branch', 'ahead-behind', 'branch-diff',  'working-diff', 'age', 'commit', 'message']\""
