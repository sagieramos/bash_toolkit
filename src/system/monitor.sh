ports() {
    _help "$@" "Usage: ports" "Show listening TCP/UDP sockets and owning processes." && return 0
    _require_command ports sudo ss || return
    sudo ss -tulpen
}

myip() {
    _help "$@" "Usage: myip" "Show local IP addresses and network interface details." && return 0
    _require_command myip hostname ip || return
    printf '%s\n' 'Local IP addresses:'
    hostname -I || return
    printf '\n%s\n' 'Network interfaces:'
    ip -br addr
}

mem() {
    _help "$@" "Usage: mem" "Show RAM usage and the 10 processes using the most memory." && return 0
    _require_command mem free ps head || return
    free -h || return
    printf '\n'
    ps aux --sort=-%mem | head -n 11
}

disk() {
    _help "$@" "Usage: disk [DIRECTORY]" "Show filesystem usage and the size of a directory." && return 0
    (( $# <= 1 )) || { printf 'Usage: disk [DIRECTORY]\n' >&2; return 2; }
    _require_command disk df du || return
    df -hT || return
    printf '\n'
    du -sh -- "${1:-$HOME}" 2>/dev/null
}

fjournal() {
    _help "$@" "Usage: fjournal" "Interactively choose a systemd unit and journal priority, then browse matching logs." && return 0
    _require_command fjournal journalctl fzf grep sed sort || return

    local unit priority
    unit=$(journalctl --no-pager --output=fields 2>/dev/null |
        grep '^_SYSTEMD_UNIT=' |
        sed 's/^_SYSTEMD_UNIT=//' |
        sort -u |
        fzf --header='Select a unit') || return 0
    priority=$(printf '%s\n' emerg alert crit err warning notice info debug |
        fzf --header='Select minimum priority') || return 0
    [[ -n "$priority" ]] || return 0

    local args=(--no-pager -p "$priority")
    [[ -n "$unit" ]] && args+=(-u "$unit")
    journalctl "${args[@]}" | fzf --ansi
}