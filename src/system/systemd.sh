fservice() {
    _help "$@" \
        "Usage: fservice [ACTION]" \
        "Interactively select a systemd service and inspect, manage, or browse it." \
        "Actions: list, status, start, stop, restart, enable, disable, journal, unit." \
        "Without ACTION, select the service first and then choose an action." && return 0
    (( $# <= 1 )) || { printf 'Usage: fservice [ACTION]\n' >&2; return 2; }

    local action="${1:-}" service
    if [[ -z "$action" ]]; then
        service=$(__funit_select service 'Select service') || return 0
        action=$(__funit_action_select 'Service action') || return 0
    elif [[ "$action" == list ]]; then
        _require_command fservice systemctl || return
        systemctl list-units --type=service --all --no-pager
        return
    else
        case "$action" in
            status|start|stop|restart|enable|disable|journal|unit) ;;
            *) printf 'fservice: unknown action: %s\n' "$action" >&2; return 2 ;;
        esac
        service=$(__funit_select service 'Select service') || return 0
    fi

    case "$action" in
        status) systemctl status "$service" --no-pager ;;
        start|stop|restart|enable|disable)
            _require_command fservice sudo systemctl || return
            sudo systemctl "$action" "$service"
            ;;
        journal)
            _require_command fservice journalctl || return
            journalctl -u "$service" -f
            ;;
        unit) systemctl cat "$service" ;;
    esac
}

ftimer() {
    _help "$@" \
        "Usage: ftimer [ACTION]" \
        "Interactively select a systemd timer and inspect, manage, or browse its service logs." \
        "Actions: list, status, start, stop, restart, enable, disable, journal, unit." \
        "Without ACTION, select the timer first and then choose an action." && return 0
    (( $# <= 1 )) || { printf 'Usage: ftimer [ACTION]\n' >&2; return 2; }

    local action="${1:-}" timer service
    if [[ -z "$action" ]]; then
        timer=$(__funit_select timer 'Select timer') || return 0
        action=$(__funit_action_select 'Timer action') || return 0
    elif [[ "$action" == list ]]; then
        _require_command ftimer systemctl || return
        systemctl list-timers --all --no-pager
        return
    else
        case "$action" in
            status|start|stop|restart|enable|disable|journal|unit) ;;
            *) printf 'ftimer: unknown action: %s\n' "$action" >&2; return 2 ;;
        esac
        timer=$(__funit_select timer 'Select timer') || return 0
    fi

    service="${timer%.timer}.service"
    case "$action" in
        status) systemctl status "$timer" --no-pager ;;
        start|stop|restart|enable|disable)
            _require_command ftimer sudo systemctl || return
            sudo systemctl "$action" "$timer"
            ;;
        journal)
            _require_command ftimer journalctl || return
            journalctl -u "$service" -f
            ;;
        unit) systemctl cat "$timer" ;;
    esac
}