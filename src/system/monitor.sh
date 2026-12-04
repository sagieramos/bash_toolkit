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
