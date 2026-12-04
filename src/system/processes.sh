fkill() {
    _help "$@" "Usage: fkill" "Select a process with fzf and send it SIGTERM." && return 0
    (( $# == 0 )) || { printf 'Usage: fkill\n' >&2; return 2; }
    _require_command fkill fzf ps awk kill || return

    local selection pid
    selection=$(ps -eo pid,comm,args --sort=-%mem |
        fzf --header='Select a process to terminate (TERM)') || return 0
    [[ -n "$selection" ]] || return 0
    pid=$(awk 'NR == 1 {print $1}' <<< "$selection")
    [[ "$pid" =~ ^[0-9]+$ ]] || { printf 'fkill: no valid process selected\n' >&2; return 1; }
    printf 'Sending TERM to PID %s\n' "$pid"
    kill -- "$pid"
}