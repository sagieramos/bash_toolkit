
#!/usr/bin/env bash

# ============================================================
# FHUB — Interactive Bash Function Hub
# ============================================================

# ------------------------------------------------------------
# Error handling
# ------------------------------------------------------------

_fhub_error() {
    printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2
}

# ------------------------------------------------------------
# Category metadata
# ------------------------------------------------------------

_fhub_category() {
    local name="${1:-}"

    case "$name" in
        bhelp|daily_help)
            printf 'Help'
            ;;

        fcd|fopen|fedit|fcopy|ftext|extract|backup|mkcd|croot|ll)
            printf 'Files'
            ;;

        fmpv)
            printf 'Media'
            ;;

        ports|myip|serve|network)
            printf 'Network'
            ;;

        mem|disk|fkill|fjournal|fservice|ftimer|fcron|update)
            printf 'System'
            ;;

        gs|glog|gco)
            printf 'Git'
            ;;

        fh|fhub)
            printf 'Shell'
            ;;

        @postgres)
            printf 'Database'
            ;;

        @redis)
            printf 'Cache'
            ;;

        *)
            printf 'Other'
            ;;
    esac
}

# ------------------------------------------------------------
# Function descriptions
# ------------------------------------------------------------

_fhub_description() {
    local name="${1:-}"

    case "$name" in
        bhelp)   printf 'Browse available function documentation' ;;
        daily_help) printf 'List public Bash functions and descriptions' ;;
        fmpv)    printf 'Find and play media files with mpv' ;;
        fcd)     printf 'Find a directory and navigate into it' ;;
        fopen)   printf 'Find and open a file' ;;
        fedit)   printf 'Find and edit a file' ;;
        fcopy)   printf 'Find and copy a file' ;;
        ftext)   printf 'Search text inside files' ;;
        extract) printf 'Extract archive files' ;;
        backup)  printf 'Create file and directory backups' ;;
        ports)   printf 'Show listening network ports' ;;
        myip)    printf 'Display network IP addresses' ;;
        mem)     printf 'Display memory usage' ;;
        disk)    printf 'Display disk usage' ;;
        fjournal) printf 'Browse system journal logs' ;;
        fkill)   printf 'Find and terminate processes' ;;
        update)  printf 'Update system packages' ;;
        mkcd)    printf 'Create a directory and enter it' ;;
        croot)   printf 'Navigate to the filesystem root' ;;
        ll)      printf 'List files in detailed format' ;;
        fh)      printf 'Search command history' ;;
        serve)   printf 'Start a local HTTP server' ;;
        gs)      printf 'Show Git status' ;;
        glog)    printf 'Browse Git commit history' ;;
        gco)     printf 'Select and switch Git branches' ;;
        fservice) printf 'Manage systemd services' ;;
        ftimer)  printf 'Manage systemd timers' ;;
        fcron)   printf 'Manage cron jobs' ;;
        @postgres) printf 'Open PostgreSQL interactive terminal' ;;
        @redis)  printf 'Open Redis command-line interface' ;;
        *)       printf 'Run the %s function' "$name" ;;
    esac
}

# ------------------------------------------------------------
# Menu data
#
# Format:
# command<TAB>label<TAB>category<TAB>description
# ------------------------------------------------------------

_fhub_menu_items() {
    local name label category description

    if [[ ! $(declare -p BASH_FUNCTIONS_PUBLIC 2>/dev/null) ]]; then
        _fhub_error "BASH_FUNCTIONS_PUBLIC is not defined."
        return 1
    fi

    for name in "${BASH_FUNCTIONS_PUBLIC[@]}"; do

        # Avoid recursively launching fhub.
        [[ "$name" == "fhub" ]] && continue

        # Only show functions that are currently loaded.
        declare -F "$name" >/dev/null 2>&1 || continue

        category=$(_fhub_category "$name")
        description=$(_fhub_description "$name")

        label="\033[1;36m${name}\033[0m"

        printf '%s\t%b\t\033[1;33m%s\033[0m\t%s\n' \
            "$name" "$label" "$category" "$description"
    done

    # Optional external tools.
    if command -v psql >/dev/null 2>&1; then
        printf '%s\t%b\t%s\t%s\n' \
            '@postgres' \
            '\033[1;35mPostgreSQL\033[0m' \
            'Database' \
            'Open PostgreSQL interactive terminal'
    fi

    if command -v redis-cli >/dev/null 2>&1; then
        printf '%s\t%b\t%s\t%s\n' \
            '@redis' \
            '\033[1;31mRedis CLI\033[0m' \
            'Cache' \
            'Open Redis command-line interface'
    fi
}

# ------------------------------------------------------------
# Plain command list
# ------------------------------------------------------------

_fhub_list() {
    local name category description

    printf '\n\033[1;36mAvailable commands\033[0m\n'
    printf '%s\n' '────────────────────────────────────────────────────────────'

    printf '%-18s %-12s %s\n' 'COMMAND' 'CATEGORY' 'DESCRIPTION'
    printf '%s\n' '────────────────────────────────────────────────────────────'

    if [[ ! $(declare -p BASH_FUNCTIONS_PUBLIC 2>/dev/null) ]]; then
        _fhub_error "BASH_FUNCTIONS_PUBLIC is not defined."
        return 1
    fi

    for name in "${BASH_FUNCTIONS_PUBLIC[@]}"; do
        [[ "$name" == "fhub" ]] && continue
        declare -F "$name" >/dev/null 2>&1 || continue

        category=$(_fhub_category "$name")
        description=$(_fhub_description "$name")

        printf '%-18s %-12s %s\n' \
            "$name" "$category" "$description"
    done

    printf '\n'
}

# ------------------------------------------------------------
# Launch selected command
# ------------------------------------------------------------

_fhub_launch() {
    local name="${1:-}"

    [[ -n "$name" ]] || return 1

    case "$name" in
        @postgres)
            if command -v psql >/dev/null 2>&1; then
                psql
            else
                _fhub_error "psql is not installed."
                return 1
            fi
            ;;

        @redis)
            if command -v redis-cli >/dev/null 2>&1; then
                redis-cli
            else
                _fhub_error "redis-cli is not installed."
                return 1
            fi
            ;;

        *)
            if declare -F "$name" >/dev/null 2>&1; then
                "$name"
            else
                _fhub_error "Function '$name' is not loaded."
                return 1
            fi
            ;;
    esac
}

# ------------------------------------------------------------
# Help
# ------------------------------------------------------------

_fhub_help() {
    cat <<'EOF'

fhub — Interactive Bash Function Hub

Usage:
  fhub                 Open the interactive launcher
  fhub [QUERY]         Open the launcher with an initial search
  fhub --list          List available commands
  fhub --help          Show this help

Navigation:
  Type                 Search commands
  Enter                Launch selected command
  Ctrl-/               Toggle dashboard preview
  Esc                  Close launcher

The dashboard is displayed in the preview panel when available.

EOF
}

# ------------------------------------------------------------
# Main launcher
# ------------------------------------------------------------

fhub() {
    local query=""
    local selected=""
    local command_name=""
    local label=""
    local category=""
    local description=""
    local dashboard_file
    local core_file
    local preview_script
    local preview_command

    # Help handling.
    if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
        if declare -F _help >/dev/null 2>&1; then
            _help "$@" "Usage: fhub [QUERY]" \
                "Open the interactive Bash function launcher."
        else
            _fhub_help
        fi
        return 0
    fi

    # List handling.
    if [[ "${1:-}" == "--list" || "${1:-}" == "-l" ]]; then
        _fhub_list
        return $?
    fi

    # Accept at most one search query.
    if (( $# > 1 )); then
        _fhub_error "Too many arguments."
        printf 'Usage: fhub [QUERY]\n' >&2
        return 2
    fi

    query="${1:-}"

    # Check dependencies.
    if ! command -v fzf >/dev/null 2>&1; then
        _fhub_error "fzf is not installed."
        return 1
    fi

    if [[ ! $(declare -p BASH_FUNCTIONS_PUBLIC 2>/dev/null) ]]; then
        _fhub_error "BASH_FUNCTIONS_PUBLIC is not defined."
        return 1
    fi

    # Resolve dashboard dependencies from the collection root.
    dashboard_file="${__BASH_FUNCTIONS_DIR}/system/dashboard.sh"
    core_file="${__BASH_FUNCTIONS_DIR}/lib/core.sh"

    # Build a safely quoted preview command.
    if [[ -f "$dashboard_file" && -f "$core_file" ]]; then
        printf -v preview_script \
            'source %q && source %q && _fhub_dashboard_watch' \
            "$core_file" "$dashboard_file"

        printf -v preview_command 'bash -c %q' "$preview_script"
    else
        preview_command="printf 'Dashboard dependencies not found. Check the collection directory.'"
    fi

    # Build and display the menu.
    selected=$(
        _fhub_menu_items |
            fzf \
                --ansi \
                --border=rounded \
                --border-label=' FHUB ' \
                --layout=reverse \
                --height=100% \
                --prompt=' Search > ' \
                --pointer='▶' \
                --marker='✓' \
                --delimiter=$'\t' \
                --with-nth=2,3,4 \
                --no-multi \
                --info=inline \
                --header='Enter: launch  •  Ctrl-/: dashboard  •  Esc: quit' \
                --preview="$preview_command" \
                --preview-window='right:50%:border-left:wrap' \
                --bind='ctrl-/:toggle-preview' \
                --query="$query"
    )

    local status=$?

    # User cancelled or closed fzf.
    if (( status != 0 )) || [[ -z "$selected" ]]; then
        return 0
    fi

    # Extract the command name from the first column.
    IFS=$'\t' read -r \
        command_name label category description <<< "$selected"

    [[ -n "$command_name" ]] || return 0

    # Launch the selected command.
    _fhub_launch "$command_name"
}

