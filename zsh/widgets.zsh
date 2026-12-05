function my-expand-dot-to-parent-directory-path() {
    if [[ "$LBUFFER" = *.. ]]; then
        LBUFFER+='/..'
    else
        LBUFFER+='.'
    fi
}

function my-redraw-prompt() {
  emulate -L zsh
  local f
  for f in chpwd $chpwd_functions precmd $precmd_functions; do
    (( $+functions[$f] )) && $f &>/dev/null
  done
  zle .reset-prompt
  zle -R
}
function my-cd-rotate() {
  emulate -L zsh
  while (( $#dirstack )) && ! pushd -q $1 &>/dev/null; do
    popd -q $1
  done
  if (( $#dirstack )); then
    my-redraw-prompt
  fi
}
function my-cd-back() { my-cd-rotate +1 }
function my-cd-forward() { my-cd-rotate -0 }
function my-cd-up() { cd .. && my-redraw-prompt }

autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line

zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N my-cd-back
zle -N my-cd-forward
zle -N my-cd-up
zle -N edit-command-line
zle -N my-expand-dot-to-parent-directory-path
