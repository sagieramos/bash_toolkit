serve() {
    _help "$@" "Usage: serve [PORT]" "Serve the current directory over HTTP (default port 8000)." && return 0
    (( $# <= 1 )) || { printf 'Usage: serve [PORT]\n' >&2; return 2; }
    local port="${1:-8000}"
    [[ "$port" =~ ^[0-9]+$ && ${#port} -le 5 ]] || {
        printf 'serve: port must be an integer from 1 to 65535\n' >&2
        return 2
    }
    port=$((10#$port))
    (( port >= 1 && port <= 65535 )) || {
        printf 'serve: port must be an integer from 1 to 65535\n' >&2
        return 2
    }
    _require_command serve python3 || return
    python3 -m http.server "$port"
}