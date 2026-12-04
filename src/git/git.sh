gs() {
    _help "$@" "Usage: gs" "Show short Git status (git status -sb)." && return 0
    (( $# == 0 )) || { printf 'Usage: gs\n' >&2; return 2; }
    _require_command gs git && git status -sb
}

glog() {
    _help "$@" "Usage: glog" "Show the latest 20 commits as a decorated graph." && return 0
    (( $# == 0 )) || { printf 'Usage: glog\n' >&2; return 2; }
    _require_command glog git && git log --oneline --graph --decorate -20
}

gco() {
    _help "$@" "Usage: gco" "Interactively select a local Git branch and switch to it." && return 0
    (( $# == 0 )) || { printf 'Usage: gco\n' >&2; return 2; }
    _require_command gco git fzf || return
    local branch
    branch=$(git branch --format='%(refname:short)' | fzf --header='Select a local Git branch') || return 0
    [[ -n "$branch" ]] && git switch -- "$branch"
}