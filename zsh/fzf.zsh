# Finding files and directories
#
#   <Tab>    on a file or directory argument: fuzzy-search everything below the directory
#            typed so far (`nvim src/ma<Tab>` searches src/ for `ma`), nearest paths first.
#            Directories only where the command wants one (cd, rmdir, ...).
#            Picking a directory leaves the cursor after its `/`; Tab again searches inside.
#   Ctrl-T   insert a path found the same way, from the current directory
#   Alt-C    cd into a directory found the same way (also Alt-Down)
#
# Other completions (options, branches, ...) are zsh's own, shown in fzf by fzf-tab.
#
# The paths come from bin/fzf-paths, which runs fd: hidden and git-ignored files included,
# ~/.fdignore filters out the noise, symlinks are not followed.

_fzf_bin=${${(%):-%x}:h}/bin

export FZF_DEFAULT_COMMAND="fd --hidden --no-ignore-vcs" # plain `fzf`; no colours, no --ansi there
export FZF_CTRL_T_COMMAND="$_fzf_bin/fzf-paths"
export FZF_ALT_C_COMMAND="$_fzf_bin/fzf-paths --type=d"
export FZF_CTRL_T_OPTS="--ansi --preview='$_fzf_bin/fzf-preview {}'"
export FZF_ALT_C_OPTS="--ansi --preview='$_fzf_bin/fzf-preview {}'"

# Searches below a directory with fzf and adds the pick as the only match.
#   usage: _fzf_complete_path [--type=d]
function _fzf_complete_path() {
  # zsh retries the completion once per matcher-list entry when it finds nothing; open
  # fzf only on the first pass, so cancelling it doesn't open it again
  [[ $_matcher_num == 1 ]] || return 1

  # Split the word being completed into the directory to search and the fzf query. The
  # directory is kept as typed (`~/`, `my\ docs/`) to go in front of the pick, and as a
  # real path (unquoted, `~` expanded) for the search.
  local typed=$PREFIX$SUFFIX word=${(Q)PREFIX}${(Q)SUFFIX}
  local typed_dir dir query
  if [[ $word == (*/|'~'|.|..|*/.|*/..) ]]; then
    typed_dir=${typed%/}/ dir=$word                         # `src/`, `..`, `~`: list it
  elif [[ $word == */* ]]; then
    typed_dir=${typed%/*}/ dir=${word%/*} query=${word##*/} # `src/ma`: `ma` in src/
  else
    dir=. query=$word                                       # `ma`: `ma` in here
  fi
  [[ $dir == '~' || $dir == '~/'* ]] && dir=$HOME${dir#\~}
  [[ -z $dir ]] && dir=/
  # A directory that doesn't exist (`sr/ma`) becomes part of the query instead.
  [[ -d $dir ]] || typed_dir= dir=. query=$word

  # fzf runs inside the directory, so the list shows paths relative to it; the prompt
  # shows the directory, so prompt and query read like the path being typed.
  local result
  result=$(builtin cd -q -- $dir && "$_fzf_bin/fzf-paths" $1 | fzf \
    --ansi --scheme=path --layout=reverse --height=75% --cycle \
    --select-1 --exit-0 \
    --bind=tab:down,btab:up,change:top \
    --preview="$_fzf_bin/fzf-preview {}" --preview-window='right,60%,<50(down,50%)' \
    --prompt="${typed_dir:-> }" --query=$query)
  [[ -n $result ]] || return 0 # cancelled; don't let zsh try again

  # A directory gets its `/` and no space after it, so another Tab searches inside it.
  local -a suffix
  [[ -d $dir/$result ]] && result+=/ suffix=(-S '')
  # -U replaces the whole word; -i/-I put back what zsh split off it (`if=` in `dd if=`)
  compadd -U -f "${suffix[@]}" -i "$IPREFIX" -I "$ISUFFIX" -p "$typed_dir" -- $result
}

# Hook the search into zsh's file and directory completion. The originals stay in use for
# command names, for paths relative to some other directory (`-W`), and for `cd -<Tab>`
# (directory stack).
autoload +X _files _cd
functions[_fzf_orig_files]=$functions[_files]
functions[_fzf_orig_cd]=$functions[_cd]

function _files() {
  if [[ $curcontext == *:-command-:* ]] || (( $argv[(I)-W*] )); then
    _fzf_orig_files "$@"
  elif (( $argv[(I)-/] )); then
    _fzf_complete_path --type=d
  else
    _fzf_complete_path
  fi
}

function _cd() {
  if [[ $curcontext == *:-command-:* || $PREFIX == [-+]* ]]; then
    _fzf_orig_cd "$@"
  else
    _fzf_complete_path --type=d
  fi
}

source /usr/share/fzf/key-bindings.zsh # Ctrl-T, Alt-C (Ctrl-R is taken over by atuin.zsh)

z4h source $ZSH_CACHE_DIR/Aloxaf/fzf-tab/fzf-tab.plugin.zsh

zstyle ':fzf-tab:*' prefix             ''
zstyle ':fzf-tab:*' continuous-trigger 'alt-enter'

# `kill <Tab>`: show the full command line of the selected process
zstyle ':fzf-tab:complete:kill:argument-rest' fzf-preview '[[ $group == "[process ID]" ]] && ps --pid=$word -o cmd --no-headers -w -w'
zstyle ':fzf-tab:complete:kill:argument-rest' fzf-flags   --preview-window=down,3,wrap
