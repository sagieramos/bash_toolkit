
#!/usr/bin/env bash

# ============================================================
# FHUB — System Dashboard
# ============================================================

# ------------------------------------------------------------
# CPU hardware information
# ------------------------------------------------------------

_fhub_dashboard_cpu_info() {
    if ! command -v lscpu >/dev/null 2>&1; then
        printf 'CPU information unavailable'
        return
    fi

    lscpu 2>/dev/null | awk -F: '
        /^Model name:/          { model = $2;          sub(/^[ \t]+/, "", model) }
        /^CPU\(s\):/            { threads = $2;        gsub(/[ \t]/, "", threads) }
        /^Core\(s\) per socket:/ { cores_per_socket = $2; gsub(/[ \t]/, "", cores_per_socket) }
        /^Socket\(s\):/         { sockets = $2;        gsub(/[ \t]/, "", sockets) }
        /^Architecture:/        { architecture = $2;   sub(/^[ \t]+/, "", architecture) }

        END {
            if (!model)            model = "Unknown processor"
            if (!threads)          threads = "?"
            if (!cores_per_socket) cores_per_socket = "?"
            if (!sockets)          sockets = "1"

            if (cores_per_socket ~ /^[0-9]+$/ && sockets ~ /^[0-9]+$/)
                cores = cores_per_socket * sockets
            else
                cores = "?"

            printf "%s\n", model
            printf "  %s cores / %s threads", cores, threads
            if (architecture) printf " / %s", architecture
        }
    '
}   

# ------------------------------------------------------------
# CPU usage
# ------------------------------------------------------------

_fhub_dashboard_cpu_usage() {
    local user nice system idle iowait irq softirq steal
    local total1 idle1 total2 idle2 diff_total diff_idle usage

    read -r _ user nice system idle iowait irq softirq steal _ \
        < /proc/stat 2>/dev/null || {
        printf 'Unavailable'
        return
    }

    total1=$((user + nice + system + idle + iowait + irq + softirq + steal))
    idle1=$((idle + iowait))

    sleep 0.5

    read -r _ user nice system idle iowait irq softirq steal _ \
        < /proc/stat 2>/dev/null || {
        printf 'Unavailable'
        return
    }

    total2=$((user + nice + system + idle + iowait + irq + softirq + steal))
    idle2=$((idle + iowait))

    diff_total=$((total2 - total1))
    diff_idle=$((idle2 - idle1))

    if (( diff_total <= 0 )); then
        printf '0%%'
        return
    fi

    usage=$(( (100 * (diff_total - diff_idle)) / diff_total ))

    printf '%s%%' "$usage"
}

# ------------------------------------------------------------
# Memory usage
# ------------------------------------------------------------

_fhub_dashboard_memory() {
    awk '
        /^MemTotal:/     { total = $2 }
        /^MemAvailable:/ { available = $2 }
        END {
            if (total <= 0) {
                print "Unavailable"
                exit
            }

            used = total - available
            percent = (used / total) * 100

            printf "%.1f%%  (%.1f / %.1f GiB)\n",
                percent,
                used / 1048576,
                total / 1048576
        }
    ' /proc/meminfo 2>/dev/null
}

# ------------------------------------------------------------
# Root filesystem usage
# ------------------------------------------------------------

_fhub_dashboard_disk() {
    if ! command -v df >/dev/null 2>&1; then
        printf 'Unavailable'
        return
    fi

    df -hP / 2>/dev/null |
        awk 'NR == 2 {
            printf "%s used / %s total (%s)\n", $3, $2, $5
        }'
}

# ------------------------------------------------------------
# Network information
# ------------------------------------------------------------

_fhub_dashboard_network() {
    local interface ip_address state

    if ! command -v ip >/dev/null 2>&1; then
        printf 'Network tools unavailable'
        return
    fi

    interface=$(
        ip route show default 2>/dev/null |
            awk 'NR == 1 {
                for (i = 1; i <= NF; i++) {
                    if ($i == "dev") {
                        print $(i + 1)
                        exit
                    }
                }
            }'
    )

    if [[ -z "$interface" ]]; then
        printf 'No default network interface'
        return
    fi

    ip_address=$(
        ip -4 -o addr show dev "$interface" 2>/dev/null |
            awk 'NR == 1 {
                sub(/\/.*/, "", $4)
                print $4
            }'
    )

    state=$(
        cat "/sys/class/net/$interface/operstate" 2>/dev/null
    )

    [[ -n "$ip_address" ]] || ip_address='No IPv4 address'
    [[ -n "$state" ]] || state='Unknown'

    printf '%s  |  %s  |  %s' \
        "$interface" "$ip_address" "$state"
}

# ------------------------------------------------------------
# Systemd services
# ------------------------------------------------------------

_fhub_dashboard_services() {
    local running failed total

    if ! command -v systemctl >/dev/null 2>&1; then
        printf 'Unavailable'
        return
    fi

    running=$(
        systemctl list-units \
            --type=service \
            --state=running \
            --no-legend \
            --plain 2>/dev/null |
            awk 'END { print NR + 0 }'
    )

    failed=$(
        systemctl list-units \
            --type=service \
            --state=failed \
            --no-legend \
            --plain 2>/dev/null |
            awk 'END { print NR + 0 }'
    )

    total=$(
        systemctl list-unit-files \
            --type=service \
            --no-legend \
            --no-pager 2>/dev/null |
            awk 'END { print NR + 0 }'
    )

    printf 'Running: %s  |  Failed: %s  |  Installed: %s' \
        "${running:-0}" "${failed:-0}" "${total:-0}"
}

# ------------------------------------------------------------
# System load
# ------------------------------------------------------------

_fhub_dashboard_load() {
    if [[ -r /proc/loadavg ]]; then
        awk '{
            printf "%s  (1m)  %s  (5m)  %s  (15m)",
                $1, $2, $3
        }' /proc/loadavg
    else
        printf 'Unavailable'
    fi
}

# ------------------------------------------------------------
# System uptime
# ------------------------------------------------------------

_fhub_dashboard_uptime() {
    if command -v uptime >/dev/null 2>&1; then
        uptime -p 2>/dev/null || uptime 2>/dev/null
    else
        printf 'Unavailable'
    fi
}

# ------------------------------------------------------------
# Dashboard display
# ------------------------------------------------------------

_fhub_dashboard_watch() {
    local cup_info cpu memory disk network services load uptime host
    local bold cyan white gray green yellow magenta red dim reset

    # Use local ANSI colors. Do not depend on whether stdout
    # is a TTY or whether core.sh initialized its color variables.
    reset=$'\033[0m'
    bold=$'\033[1m'
    dim=$'\033[2m'
    cyan=$'\033[36m'
    white=$'\033[37m'
    gray=$'\033[90m'
    green=$'\033[32m'
    yellow=$'\033[33m'
    magenta=$'\033[35m'
    red=$'\033[31m'

    host=$(hostname 2>/dev/null || printf 'Unknown host')

    # Exit cleanly when fzf closes the preview.
    trap 'exit 0' INT TERM HUP

    while :; do
	cpu_info=$(_fhub_dashboard_cpu_info)
        cpu=$(_fhub_dashboard_cpu_usage)
        memory=$(_fhub_dashboard_memory)
        disk=$(_fhub_dashboard_disk)
        network=$(_fhub_dashboard_network)
        services=$(_fhub_dashboard_services)
        load=$(_fhub_dashboard_load)
        uptime=$(_fhub_dashboard_uptime)

        # Clear the preview.
        printf '\033[H\033[2J'

        printf '%s%s%s\n' "$bold$cyan" \
            '  ◈ SYSTEM OVERVIEW' "$reset"

        printf '  %s%s%s\n' "$white" "$host" "$reset"
        printf '  %s\n' "$(date '+%a %d %b %Y  %H:%M:%S' 2>/dev/null)"

        printf '\n%s\n' "${gray}  ──────────────────────────────────────────${reset}"

	printf '\n%s\n' "${bold}${cyan}  PROCESSOR${reset}"
	printf '  %s\n' "$cpu_info"

        printf '\n%s\n' "${bold}${cyan}  PERFORMANCE${reset}"
        printf '  %-12s %s%s%s\n' 'CPU' "$green" "$cpu" "$reset"
        printf '  %-12s %s%s%s\n' 'MEMORY' "$yellow" "$memory" "$reset"
        printf '  %-12s %s%s%s\n' 'ROOT DISK' "$magenta" "$disk" "$reset"

        printf '\n%s\n' "${bold}${cyan}  NETWORK${reset}"
        printf '  %s\n' "$network"

        printf '\n%s\n' "${bold}${cyan}  SYSTEM${reset}"
        printf '  %-12s %s\n' 'Load' "$load"
        printf '  %-12s %s\n' 'Uptime' "$uptime"

	printf '\n%s\n' "${bold}${cyan}  SERVICES${reset}"
	printf '  %s\n' "$services"
        printf '\n%s\n' "${gray}  ──────────────────────────────────────────${reset}"
        printf '  %sRefreshing every 2 seconds%s\n' "$dim" "$reset"

        sleep 2
    done
}

