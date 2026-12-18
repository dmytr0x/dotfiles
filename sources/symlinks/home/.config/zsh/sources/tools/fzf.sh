# Catppuccin Mocha (dark) / Latte (light), picked by macOS appearance at shell start.
# Source: https://github.com/catppuccin/fzf
if [[ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" == "Dark" ]]; then
  FZF_COLORS="\
bg+:#1e1e2e,\
preview-bg:-1,\
selected-bg:#45475a,\
border:#6b6b6b,\
spinner:#f5e0dc,\
hl:#f38ba8,\
fg:#cdd6f4,\
header:#f38ba8,\
info:#cba6f7,\
pointer:#f5e0dc,\
marker:#b4befe,\
fg+:#cdd6f4,\
prompt:#cba6f7,\
hl+:#f38ba8\
"
else
  FZF_COLORS="\
bg+:#ccd0da,\
preview-bg:-1,\
selected-bg:#bcc0cc,\
border:#9ca0b0,\
spinner:#dc8a78,\
hl:#d20f39,\
fg:#4c4f69,\
header:#d20f39,\
info:#8839ef,\
pointer:#dc8a78,\
marker:#7287fd,\
fg+:#4c4f69,\
prompt:#8839ef,\
hl+:#d20f39\
"
fi

FZF_PREVIEW_SCRIPT="~/.local/bin/fzf-preview"

export FZF_SKIP=".git,.npm,node_modules"
export FZF_DEFAULT_OPTS="
 --height=90%
 --layout=reverse
 --info=inline
 --margin=0
 --padding=0
 --walker-skip=$FZF_SKIP
 --preview-window=down:50%
 --preview='$FZF_PREVIEW_SCRIPT {}'
 --bind 'ctrl-/:change-preview-window(right:50%|hidden|down:50%)'
 --color='$FZF_COLORS'
"

# CTRL-T: Paste the selected files onto the command-line.
export FZF_CTRL_T_OPTS="
  $FZF_DEFAULT_OPTS
  --header 'Paste the selected files onto the command-line'
"

# ALT-C: cd into the selected directory.
export FZF_ALT_C_OPTS="
  $FZF_DEFAULT_OPTS
  --header 'cd into the selected directory'
"

# CTRL-R: Paste the selected command from history onto the command-line.
# CTRL-/ to toggle small preview window to see the full command
# CTRL-Y to copy the command into clipboard using pbcopy
# export FZF_CTRL_R_OPTS="
#   --preview 'echo {}' --preview-window down:3:wrap
#   --bind 'ctrl-/:toggle-preview'
#   --bind 'ctrl-y:execute-silent(echo -n {2..} | pbcopy)+abort'
#   --header 'Press CTRL-Y to copy command into clipboard'"

# Auto suggest by trigger
export FZF_COMPLETION_TRIGGER="~~"
export FZF_COMPLETION_OPTS=$FZF_DEFAULT_OPTS

# Display shortcuts
fzf-show-shortcuts() {
    fzf \
    --header="Shortcuts" \
    --header-lines=0 \
    --prompt "Phrase> " \
    --ansi \
    --no-preview \
    --layout=reverse \
    --info=inline \
    --bind "enter:become()" \
    --bind "ctrl-e:execute(\$EDITOR ~/.config/zsh/data/shortcuts)+reload(cat ~/.config/zsh/data/shortcuts)" \
    < ~/.config/zsh/data/shortcuts
}

# Edit popular file/directory {
fzf-edit-popular() {
  files=$(for p (
    "$HOME/.zshrc"
    "$HOME/.zshenv"
    "$HOME/.zprofile"
    "$HOME/.gitconfig"
    "$HOME/.gitignore_global"
  ); do echo $p; done)

  projects=$(fd \
    --base-directory "$HOME" \
    --search-path "$HOME/Work" \
    --type dir \
    --min-depth 2 \
    --max-depth 2 \
    --exclude .git \
    --exclude node_modules \
    --color always
  )

  configs=$(fd \
    --base-directory "$HOME" \
    --search-path "$HOME/.config" \
    --search-path "$HOME/dotfiles" \
    --search-path "$HOME/.local/bin" \
    --search-path "$HOME/.zsources" \
    --type file \
    --type dir \
    --type symlink \
    --follow \
    --exclude .git \
    --exclude node_modules \
    --color always
  )

  echo "$files\n$configs\n$projects" | \
    fzf \
    --header="Edit popular file/directory" \
    --ansi \
    --bind 'enter:become($EDITOR -- {})'
}
alias ffc='fzf-edit-popular'
# }

# Advanced customization of fzf options via _fzf_comprun function
# - The first argument to the function is the name of the command.
# - You should make sure to pass the rest of the arguments to fzf.
_fzf_comprun() {
  local command=$1
  shift

  case "$command" in
    cd)           fzf --preview 'eza --tree --level=2 --color=always -- {} | head -200' "$@" ;;
    export|unset) fzf --preview-window="hidden" "$@" ;;
    ssh)          fzf --preview 'dig {}' "$@" ;;
    *)            fzf --preview '$FZF_PREVIEW_SCRIPT {}' "$@" ;;
  esac
}

# Set up fzf file/directory bindings and fuzzy completion without its history binding.
FZF_CTRL_R_COMMAND= eval "$(fzf --zsh)"

# Files RipGrep
frg() {
  fzf --disabled --ansi --multi --query "${1:-}" \
    --bind 'start,change:reload:rg --line-number --no-heading --color=always --smart-case -- {q} . || :' \
    --delimiter : \
    --preview 'bat --style=numbers --color=always --highlight-line {2} -- {1}' \
    --preview-window 'right,60%,+{2}/2' \
    --bind 'enter:become(if [ "$FZF_SELECT_COUNT" -eq 0 ]; then $EDITOR +{2} -- {1}; else $EDITOR +cw -q {+f}; fi)'
}
