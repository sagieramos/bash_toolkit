
#!/usr/bin/env bash

# ============================================================
# FCRON — Interactive Cron Job Manager
# ============================================================

# Internal storage for the current user's crontab.
__FCRON_LINES=()

# ------------------------------------------------------------
# Dependencies
# ------------------------------------------------------------

_fcron_require() {
    local cmd

    for cmd in "$@"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            printf '[ERROR] Required command not found: %s\n' "$cmd" >&2
            return 1
        fi
    done
}

# ------------------------------------------------------------
# Read current user's crontab
# ------------------------------------------------------------

_fcron_read() {
    local tmp

    __FCRON_LINES=()

    tmp=$(mktemp) || return 1

    if crontab -l > "$tmp" 2>/dev/null; then
        mapfile -t __FCRON_LINES < "$tmp"
    fi

    rm -f -- "$tmp"
}

# ------------------------------------------------------------
# Install a crontab file
# ------------------------------------------------------------

_fcron_install() {
    local file="${1:-}"

    [[ -f "$file" ]] || {
        printf '[ERROR] Crontab file not found.\n' >&2
        return 1
    }

    if crontab "$file"; then
        printf '[SUCCESS] Crontab updated successfully.\n'
        return 0
    fi

    printf '[ERROR] Failed to install crontab.\n' >&2
    return 1
}

# ------------------------------------------------------------
# Check whether a line is a cron job
# ------------------------------------------------------------

_fcron_is_job() {
    local line="${1:-}"

    [[ -n "$line" ]] || return 1

    awk '
        /^[[:space:]]*#/ { exit 1 }
        /^[[:space:]]*$/ { exit 1 }
        /^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=/ { exit 1 }
        NF >= 6 { exit 0 }
        $1 ~ /^@/ && NF >= 2 { exit 0 }
        { exit 1 }
    ' <<< "$line"
}

# ------------------------------------------------------------
# Display cron jobs
# ------------------------------------------------------------

_fcron_list() {
    local i count=0

    _fcron_read || return 1

    printf '\n'
    printf '\033[1;36m  FCRON / SCHEDULED JOBS\033[0m\n'
    printf '%s\n' '  ──────────────────────────────────────────────────────'

    for i in "${!__FCRON_LINES[@]}"; do
        if _fcron_is_job "${__FCRON_LINES[$i]}"; then
            ((count += 1))
            printf '\n  \033[1;33m[%s]\033[0m %s\n' \
                "$count" "${__FCRON_LINES[$i]}"
        fi
    done

    if (( count == 0 )); then
        printf '\n  No scheduled jobs found.\n'
    fi

    printf '\n  Total scheduled jobs: %s\n\n' "$count"
}

# ------------------------------------------------------------
# Select a cron job with fzf
# ------------------------------------------------------------

_fcron_select_entry() {
    local i count=0
    local menu=""
    local selected

    _fcron_read || return 1

    for i in "${!__FCRON_LINES[@]}"; do
        if _fcron_is_job "${__FCRON_LINES[$i]}"; then
            ((count += 1))
            menu+=$(printf '%s\t%s\n' "$i" "${__FCRON_LINES[$i]}")
        fi
    done

    if (( count == 0 )); then
        printf '[INFO] No scheduled jobs found.\n'
        return 1
    fi

    selected=$(
        printf '%s' "$menu" |
            fzf \
                --ansi \
                --border=rounded \
                --border-label=' FCRON / SELECT JOB ' \
                --delimiter=$'\t' \
                --with-nth=2 \
                --layout=reverse \
                --height=80% \
                --prompt=' Cron job > ' \
                --header='ENTER: select  |  ESC: cancel'
    ) || return 1

    [[ -n "$selected" ]] || return 1

    # Return the original line index and job.
    IFS=$'\t' read -r REPLY FCRON_SELECTED_ENTRY <<< "$selected"
}

# ------------------------------------------------------------
# Confirm an action
# ------------------------------------------------------------

_fcron_confirm() {
    local prompt="${1:-Are you sure?}"
    local answer

    read -r -p "$prompt [y/N]: " answer

    [[ "$answer" =~ ^[Yy]$ ]]
}

# ------------------------------------------------------------
# Add a cron job
# ------------------------------------------------------------

_fcron_add() {
    local entry
    local tmp

    _fcron_read || return 1

    printf '\n'
    printf '\033[1;36mAdd a cron job\033[0m\n'
    printf 'Example: */5 * * * * /home/user/script.sh\n\n'

    read -r -e -p 'Cron expression and command: ' entry

    [[ -n "$entry" ]] || {
        printf '[INFO] Nothing added.\n'
        return 0
    }

    if ! _fcron_is_job "$entry"; then
        printf '[ERROR] This does not look like a valid cron job line.\n'
        return 1
    fi

    tmp=$(mktemp) || return 1

    # Preserve existing entries, comments and environment settings.
    printf '%s\n' "${__FCRON_LINES[@]}" > "$tmp"
    printf '%s\n' "$entry" >> "$tmp"

    _fcron_install "$tmp"
    local status=$?

    rm -f -- "$tmp"
    return "$status"
}

# ------------------------------------------------------------
# Edit a selected cron job
# ------------------------------------------------------------

_fcron_edit() {
    local index
    local current
    local replacement
    local tmp

    _fcron_select_entry || return 1

    index="$REPLY"
    current="$FCRON_SELECTED_ENTRY"

    printf '\n'
    printf '\033[1;36mEdit cron job\033[0m\n\n'
    printf 'Current: %s\n\n' "$current"

    read -r -e -p 'New entry: ' replacement

    [[ -n "$replacement" ]] || {
        printf '[INFO] Edit cancelled.\n'
        return 0
    }

    if ! _fcron_is_job "$replacement"; then
        printf '[ERROR] This does not look like a valid cron job line.\n'
        return 1
    fi

    tmp=$(mktemp) || return 1

    _fcron_read || {
        rm -f -- "$tmp"
        return 1
    }

    if [[ ! "${__FCRON_LINES[$index]+present}" ]]; then
        printf '[ERROR] Selected entry no longer exists.\n'
        rm -f -- "$tmp"
        return 1
    fi

    __FCRON_LINES[$index]="$replacement"

    printf '%s\n' "${__FCRON_LINES[@]}" > "$tmp"

    _fcron_install "$tmp"
    local status=$?

    rm -f -- "$tmp"
    return "$status"
}

# ------------------------------------------------------------
# Remove a selected cron job
# ------------------------------------------------------------

_fcron_remove() {
    local index
    local current
    local tmp
    local i

    _fcron_select_entry || return 1

    index="$REPLY"
    current="$FCRON_SELECTED_ENTRY"

    printf '\n'
    printf '\033[1;36mSelected cron job\033[0m\n\n'
    printf '  %s\n\n' "$current"

    _fcron_confirm "Remove this scheduled job?" || {
        printf '[INFO] Removal cancelled.\n'
        return 0
    }

    tmp=$(mktemp) || return 1

    _fcron_read || {
        rm -f -- "$tmp"
        return 1
    }

    if [[ ! "${__FCRON_LINES[$index]+present}" ]]; then
        printf '[ERROR] Selected entry no longer exists.\n'
        rm -f -- "$tmp"
        return 1
    fi

    for i in "${!__FCRON_LINES[@]}"; do
        [[ "$i" == "$index" ]] && continue
        printf '%s\n' "${__FCRON_LINES[$i]}" >> "$tmp"
    done

    _fcron_install "$tmp"
    local status=$?

    rm -f -- "$tmp"
    return "$status"
}

# ------------------------------------------------------------
# Cron execution logs
# ------------------------------------------------------------

_fcron_logs() {
    printf '\n'
    printf '\033[1;36m  FCRON / EXECUTION LOGS\033[0m\n'
    printf '%s\n\n' '  ──────────────────────────────────────────────'

    if command -v journalctl >/dev/null 2>&1; then
        journalctl -u cron.service \
            --since today \
            --no-pager \
            -n 100 2>/dev/null

        return
    fi

    if [[ -r /var/log/syslog ]]; then
        grep -E 'CRON|CROND' /var/log/syslog | tail -n 100
        return
    fi

    printf '[WARNING] Cron logs are unavailable.\n'
}

# ------------------------------------------------------------
# Main interactive menu
# ------------------------------------------------------------

_fcron_menu() {
    local selected

    selected=$(
        printf '%s\n' \
            'List scheduled jobs' \
            'Add a cron job' \
            'Edit a cron job' \
            'Remove a cron job' \
            'View execution logs' |
            fzf \
                --ansi \
                --border=rounded \
                --border-label=' FCRON / CRON MANAGER ' \
                --height=70% \
                --layout=reverse \
                --prompt=' Action > ' \
                --header='Manage your user crontab'
    ) || return 0

    case "$selected" in
        'List scheduled jobs')
            _fcron_list
            ;;
        'Add a cron job')
            _fcron_add
            ;;
        'Edit a cron job')
            _fcron_edit
            ;;
        'Remove a cron job')
            _fcron_remove
            ;;
        'View execution logs')
            _fcron_logs
            ;;
    esac
}

# ------------------------------------------------------------
# Help
# ------------------------------------------------------------

_fcron_help() {
    cat <<'EOF'

fcron — Interactive Cron Job Manager

Usage:
  fcron                 Open interactive menu
  fcron list            List scheduled jobs
  fcron add             Add a scheduled job
  fcron edit             Edit a scheduled job
  fcron remove           Remove a scheduled job
  fcron logs             View cron execution logs
  fcron --help           Show this help

Features:
  - Manage your current user's crontab
  - Preserve comments and environment variables
  - Add, edit and remove scheduled jobs
  - Inspect cron execution logs

Examples:
  fcron
  fcron list
  fcron add

EOF
}

# ------------------------------------------------------------
# Public command
# ------------------------------------------------------------

fcron() {
    _help "$@" \
        "Usage: fcron [list|add|edit|remove|logs]" \
        "Interactively manage your user's cron jobs." &&
        return 0

    local action="${1:-menu}"

    (( $# <= 1 )) || {
        printf 'Usage: fcron [list|add|edit|remove|logs]\n' >&2
        return 2
    }

    _fcron_require crontab || return 1

    case "$action" in
        --help|-h)
            _fcron_help
            ;;
        list|-l)
            _fcron_list
            ;;
        add)
            _fcron_add
            ;;
        edit)
            _fcron_require fzf || return 1
            _fcron_edit
            ;;
        remove|rm)
            _fcron_require fzf || return 1
            _fcron_remove
            ;;
        logs|log)
            _fcron_logs
            ;;
        menu)
            _fcron_require fzf || return 1
            _fcron_menu
            ;;
        *)
            printf '[ERROR] Unknown action: %s\n' "$action" >&2
            printf 'Usage: fcron [list|add|edit|remove|logs]\n' >&2
            return 2
            ;;
    esac
}

