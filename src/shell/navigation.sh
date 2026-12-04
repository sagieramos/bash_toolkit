mkcd() {
    _help "$@" "Usage: mkcd DIRECTORY" "Create a directory, including parents, then enter it." && return 0
    [[ -n "${1:-}" ]] && (( $# == 1 )) || { printf 'Usage: mkcd DIRECTORY\n' >&2; return 2; }
    mkdir -p -- "$1" && cd -- "$1"
}

croot() {
    _help "$@" "Usage: croot" "Change to the root of the current Git repository." && return 0
    (( $# == 0 )) || { printf 'Usage: croot\n' >&2; return 2; }
    local root
    root=$(git rev-parse --show-toplevel 2>/dev/null) || {
        printf 'croot: not inside a Git repository\n' >&2
        return 1
    }
    cd -- "$root"
}

unalias ll 2>/dev/null || true
ll() {
    _help "$@" "Usage: ll [PATH...]" "List files with eza when available, otherwise use ls." && return 0
    if command -v eza >/dev/null 2>&1; then
        eza -lah --group-directories-first -- "$@"
    else
        ls -lah -- "$@"
    fi
}