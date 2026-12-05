autoload -Uz compinit
compinit -d ${XDG_CACHE_HOME:-~/.cache}/.zcompdump-$ZSH_VERSION
autoload -Uz bashcompinit
bashcompinit # az.completion is a bash completion script

# Configure completions.
# Matching tries an exact prefix, then partial words (`f.b` -> `foo.bar`), then a substring
# anywhere. The `+` makes each step extend the previous one, so all stay case-insensitive.
zstyle ':completion:*'                  matcher-list    'm:{a-zA-Z}={A-Za-z}' '+r:|[._-]=* r:|=*' '+l:|=* r:|=*'
zstyle ':completion:*:descriptions'     format          '[%d]'
zstyle ':completion:*'                  completer       _complete
zstyle ':completion:*:*:-subscript-:*'  tag-order       indexes parameters
zstyle ':completion:*'                  squeeze-slashes true
zstyle '*'                              single-ignored  show
zstyle ':completion:*:(rm|kill|diff):*' ignore-line     other
zstyle ':completion:*:rm:*'             file-patterns   '*:all-files'
zstyle ':completion:*:processes'        command         "ps -u $USER -o pid,user,comm,cmd -w -w"
zstyle ':completion::complete:*'        use-cache       on
zstyle ':completion::complete:*'        cache-path      ${XDG_CACHE_HOME:-$HOME/.cache}/zcompcache-$ZSH_VERSION

z4h source $ZSH_CACHE_DIR/az.completion
z4h source $ZSH_CACHE_DIR/git.plugin.zsh
z4h source $ZSH_CACHE_DIR/pj.plugin.zsh
z4h source $ZSH_CACHE_DIR/kubectl.plugin.zsh
