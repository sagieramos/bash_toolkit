
#!/usr/bin/env bash

# ============================================================
# FPORT — Interactive Port Inspector and Manager
# ============================================================

# ------------------------------------------------------------
# Main function
# ------------------------------------------------------------

fport() {
    _help "$@" \
        "Usage: fport [PORT]" \
        "Inspect listening ports, identify processes and terminate them." &&
        return 0

    local port="${1:-}"
    local selected
    local action
    local pids
    local pid
    local signal
    local process_info
    local status

    # Validate arguments.
    if (( $# > 1 )); then
        printf 'Usage: fport [PORT]\n' >&2
        return 2
    fi

    if [[ -n "$port" && ! "$port" =~ ^[0-9]{1,5}$ ]]; then
        printf '[ERROR] Invalid port number: %s\n' "$port" >&2
        return 2
    fi

    if [[ -n "$port" ]] && (( port < 1 || port > 65535 )); then
        printf '[ERROR] Port must be between 1 and 65535.\n' >&2
        return 2
    fi

    # Dependencies.
    if ! command -v ss >/dev/null 2>&1; then
        printf '[ERROR] ss is required. Install iproute2.\n' >&2
        return 1
    fi

    if ! command -v fzf >/dev/null 2>&1; then
        printf '[ERROR] fzf is required.\n' >&2
        return 1
    fi

    # Collect socket information.
    local socket_data

    socket_data=$(ss -H -lntup 2>/dev/null)

    if [[ -z "$socket_data" ]]; then
        printf '[INFO] No listening or bound sockets found.\n'
        return 0
    fi

    # Filter by port when supplied.
    if [[ -n "$port" ]]; then
        socket_data=$(
            awk -v port="$port" '
                {
                    address = $5
                    sub(/^.*:/, "", address)

                    if (address == port)
                        print
                }
            ' <<< "$socket_data"
        )
    fi

    if [[ -z "$socket_data" ]]; then
        printf '[INFO] No sockets found on port %s.\n' "$port"
        return 0
    fi

    # Interactive selection.
    selected=$(
        printf '%s\n' "$socket_data" |
            fzf \
                --ansi \
                --border=rounded \
                --border-label=' FPORT / PORT INSPECTOR ' \
                --header='ENTER: inspect  |  ESC: quit' \
                --prompt=' Port > ' \
                --layout=reverse \
                --height=100% \
                --no-multi \
                --preview-window='down:40%:wrap' \
                --preview='
                    line={}
                    printf "%s\n\n" "$line"

                    pids=$(printf "%s\n" "$line" |
                        grep -oE "pid=[0-9]+" |
                        cut -d= -f2 |
                        sort -u)

                    if [ -n "$pids" ]; then
                        for pid in $pids; do
                            ps -p "$pid" -o pid,ppid,user,stat,%cpu,%mem,etime,args
                        done
                    else
                        printf "Process information unavailable.\n"
                    fi
                '
    )

    status=$?

    [[ $status -eq 0 && -n "$selected" ]] || return 0

    # Extract process IDs.
    pids=$(
        grep -oE 'pid=[0-9]+' <<< "$selected" |
            cut -d= -f2 |
            sort -nu
    )

    printf '\n'
    printf '%s\n' '────────────────────────────────────────────'
    printf '%s\n' 'PORT INSPECTION'
    printf '%s\n' '────────────────────────────────────────────'
    printf '%s\n' "$selected"
    printf '\n'

    if [[ -z "$pids" ]]; then
        printf '[WARNING] Process information is unavailable.\n'
        printf 'Try running the command with sudo for additional visibility.\n'
        return 1
    fi

    printf '%s\n' 'PROCESS INFORMATION'

    for pid in $pids; do
        ps -p "$pid" \
            -o pid,ppid,user,stat,%cpu,%mem,etime,args
    done

    printf '\n'
    printf '%s\n' 'ACTIONS'
    printf '  [1] Terminate process (SIGTERM)\n'
    printf '  [2] Force kill process (SIGKILL)\n'
    printf '  [3] Cancel\n'
    printf '\n'

    read -r -p 'Select action [1/2/3]: ' action

    case "$action" in
        1)
            signal="TERM"
            ;;
        2)
            signal="KILL"
            ;;
        *)
            printf '[INFO] Cancelled.\n'
            return 0
            ;;
    esac

    printf '\n'

    for pid in $pids; do
        if ! kill -0 "$pid" 2>/dev/null; then
            printf '[INFO] PID %s is no longer running.\n' "$pid"
            continue
        fi

        process_info=$(ps -p "$pid" -o comm= 2>/dev/null)

        printf 'Terminate %s (PID %s) with SIG%s? [y/N] ' \
            "${process_info:-unknown}" "$pid" "$signal"

        read -r action

        [[ "$action" =~ ^[Yy]$ ]] || {
            printf '[INFO] Skipped PID %s.\n' "$pid"
            continue
        }

        if kill "-$signal" "$pid" 2>/dev/null; then
            printf '[SUCCESS] Sent SIG%s to PID %s.\n' "$signal" "$pid"
        elif sudo kill "-$signal" "$pid" 2>/dev/null; then
            printf '[SUCCESS] Sent SIG%s to PID %s using sudo.\n' "$signal" "$pid"
        else
            printf '[ERROR] Could not terminate PID %s.\n' "$pid"
        fi
    done
}

