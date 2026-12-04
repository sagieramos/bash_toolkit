
#!/usr/bin/env bash
#
# cron.sh
# Interactive management of the current user's crontab.
#
# Commands:
#   fcron              Interactive cron manager
#   fcron list         List current cron entries
#   fcron add          Add a cron entry
#   fcron edit         Edit the complete crontab
#   fcron remove       Select and remove an entry
#   fcron --help       Show help
#

# -------------------------------------------------------------------
# Internal helpers
# -------------------------------------------------------------------

_fcron_read() {
    local -n entries_ref="$1"

    entries_ref=()
    mapfile -t entries_ref < <(crontab -l 2>/dev/null || true)
}

_fcron_write() {
    local -n entries_ref="$1"

    if ((${#entries_ref[@]} == 0)); then
        crontab -r
        return $?
    fi

    printf '%s\n' "${entries_ref[@]}" | crontab -
}

_fcron_require() {
    _require_command fcron crontab || return $?
}

_fcron_list() {
    local -a entries=()

    _fcron_read entries

    if ((${#entries[@]} == 0)); then
        __info "Your crontab is empty."
        return 0
    fi

    __section "Current user's crontab"

    local i
    for i in "${!entries[@]}"; do
        printf '  %3d  %s\n' "$((i + 1))" "${entries[$i]}"
    done
}

_fcron_add() {
    local entry
    local -a entries=()

    _fcron_read entries

    printf '%s\n' "Enter the cron expression and command."
    printf '%s\n' "Example: */5 * * * * /usr/bin/date >> /tmp/date.log"

    read -r -e -p "Cron entry: " entry || return 1

    if [[ -z "$entry" ]]; then
        __warn "No entry supplied. Nothing was added."
        return 1
    fi

    entries+=("$entry")

    if _fcron_write entries; then
        __success "Cron entry added."
    else
        __error "Failed to update your crontab."
        return 1
    fi
}

_fcron_edit() {
    __info "Opening your crontab editor..."
    crontab -e
}

_fcron_select_entry() {
    local -n entries_ref="$1"

    local selected
    local index

    if ((${#entries_ref[@]} == 0)); then
        __info "There are no cron entries to select."
        return 1
    fi

    _require_command fcron fzf || return $?

    selected=$(
        local i
        for i in "${!entries_ref[@]}"; do
            printf '%s\t%s\n' "$i" "${entries_ref[$i]}"
        done |
            fzf \
                --height=70% \
                --reverse \
                --border \
                --delimiter=$'\t' \
                --with-nth=2.. \
                --prompt="Select cron entry > " \
                --preview-window=down:3:wrap
    ) || return 1

    [[ -n "$selected" ]] || return 1

    index="${selected%%$'\t'*}"

    [[ "$index" =~ ^[0-9]+$ ]] || return 1
    ((index < ${#entries_ref[@]})) || return 1

    printf '%s\n' "$index"
}

_fcron_confirm() {
    local prompt="${1:-Are you sure?}"
    local answer

    read -r -p "$prompt [y/N]: " answer || return 1

    [[ "$answer" =~ ^[Yy]$ ]]
}

_fcron_remove() {
    local -a entries=()
    local index
    local entry

    _fcron_read entries

    index=$(_fcron_select_entry entries) || return 0

    entry="${entries[$index]}"

    printf '\nSelected entry:\n  %s\n\n' "$entry"

    if ! _fcron_confirm "Remove this cron entry?"; then
        __info "Removal cancelled."
        return 0
    fi

    unset 'entries[index]'
    entries=("${entries[@]}")

    if _fcron_write entries; then
        __success "Cron entry removed."
    else
        __error "Failed to update your crontab."
        return 1
    fi
}

_fcron_edit_entry() {
    local -a entries=()
    local index
    local replacement

    _fcron_read entries

    index=$(_fcron_select_entry entries) || return 0

    printf '\nCurrent entry:\n  %s\n\n' "${entries[$index]}"

    read -r -e -p "Replacement entry: " replacement || return 1

    if [[ -z "$replacement" ]]; then
        __warn "Empty entry rejected. Nothing changed."
        return 1
    fi

    entries[$index]="$replacement"

    if _fcron_write entries; then
        __success "Cron entry updated."
    else
        __error "Failed to update your crontab."
        return 1
    fi
}

_fcron_manage_entry() {
    local -a entries=()
    local index
    local action

    _fcron_read entries

    index=$(_fcron_select_entry entries) || return 0

    printf '\nSelected entry:\n  %s\n\n' "${entries[$index]}"

    action=$(
        printf '%s\n' View Edit Remove Cancel |
            fzf \
                --height=40% \
                --reverse \
                --border \
                --prompt="Select action > "
    ) || return 0

    case "$action" in
        View)
            return 0
            ;;
        Edit)
            read -r -e -p "Replacement entry: " replacement || return 1

            if [[ -z "$replacement" ]]; then
                __warn "Empty entry rejected."
                return 1
            fi

            entries[$index]="$replacement"

            if _fcron_write entries; then
                __success "Cron entry updated."
            else
                __error "Failed to update your crontab."
                return 1
            fi
            ;;
        Remove)
            if ! _fcron_confirm "Remove this cron entry?"; then
                __info "Removal cancelled."
                return 0
            fi

            unset 'entries[index]'
            entries=("${entries[@]}")

            if _fcron_write entries; then
                __success "Cron entry removed."
            else
                __error "Failed to update your crontab."
                return 1
            fi
            ;;
        Cancel)
            return 0
            ;;
    esac
}

_fcron_menu() {
    local action

    _require_command fcron fzf || return $?

    action=$(
        printf '%s\n' \
            "List entries" \
            "Select an entry" \
            "Add an entry" \
            "Edit crontab" \
            "Remove an entry" \
            "Exit" |
            fzf \
                --height=50% \
                --reverse \
                --border \
                --prompt="Cron manager > "
    ) || return 0

    case "$action" in
        "List entries")
            _fcron_list
            ;;
        "Select an entry")
            _fcron_manage_entry
            ;;
        "Add an entry")
            _fcron_add
            ;;
        "Edit crontab")
            _fcron_edit
            ;;
        "Remove an entry")
            _fcron_remove
            ;;
        "Exit"|"")
            return 0
            ;;
    esac
}

# -------------------------------------------------------------------
# Public function: fcron
# -------------------------------------------------------------------

fcron() {
    _help "$@" \
        "Usage: fcron [list|add|edit|remove|help]" \
        "Interactively manage your current user's crontab." \
        "" \
        "Commands:" \
        "  fcron              Open interactive cron manager." \
        "  fcron list         List current cron entries." \
        "  fcron add          Add a cron entry." \
        "  fcron edit         Edit the complete crontab." \
        "  fcron remove       Select and remove an entry." \
        "  fcron --help       Show this help." \
        "" \
        "Requires: crontab, fzf (for interactive selection)." \
        && return 0

    _fcron_require || return $?

    case "${1:-}" in
        list)
            _fcron_list
            ;;
        add)
            _fcron_add
            ;;
        edit)
            _fcron_edit
            ;;
        remove)
            _fcron_remove
            ;;
        help)
            fcron --help
            ;;
        "")
            _fcron_menu
            ;;
        *)
            __error "Unknown command: $1"
            printf 'Usage: fcron [list|add|edit|remove|help]\n' >&2
            return 2
            ;;
    esac
}

