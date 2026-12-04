__funit_select() {
    local type="${1:?Unit type required}"
    local prompt="${2:-Select systemd unit}"
    local selected

    _require_command __funit_select systemctl fzf || return
    selected=$(
        systemctl list-units \
            --type="$type" \
            --all \
            --no-legend \
            --no-pager |
        awk '{print $1}' |
        sort -u |
        fzf --height=70% \
            --reverse \
            --border \
            --prompt="$prompt > " \
            --preview='systemctl status --no-pager {} 2>&1' \
            --preview-window=right:60%:wrap
    ) || return 1

    [[ -n "$selected" ]] || return 1
    printf '%s\n' "$selected"
}

__funit_action_select() {
    local prompt="${1:-Select systemd action}"
    local selected

    _require_command __funit_action_select fzf || return
    selected=$(
        printf '%s\n' status start stop restart enable disable journal unit |
            fzf --height=50% --reverse --border --prompt="$prompt > "
    ) || return 1

    [[ -n "$selected" ]] || return 1
    printf '%s\n' "$selected"
}