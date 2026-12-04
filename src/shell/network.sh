
serve() {
    if [[ ${1-} == -h || ${1-} == --help ]]; then
        cat <<'EOF'
Usage:
  serve [OPTIONS] [PORT] [DIRECTORY]

Description:
  Start a lightweight HTTP server to share files from a directory.
  Uses Python's built-in HTTP server without additional dependencies.

Options:
  -p, --port PORT       Specify the listening port (default: 8000).
  -b, --bind ADDRESS    Specify the network interface to bind to.
  -a, --all             Listen on all network interfaces (0.0.0.0).
  -h, --help            Display this help message.

Arguments:
  PORT                  Listening port (1–65535).
  DIRECTORY             Directory to serve (default: current directory).

Examples:
  serve
  serve 9000
  serve ./dist
  serve 9000 ./dist
  serve --all
  serve -p 9000 -b 0.0.0.0 ./dist

Notes:
  - Press Ctrl+C to stop the server.
  - Binding to 0.0.0.0 exposes the server on available network interfaces.
  - Use this server for temporary file sharing and development.
EOF
        return 0
    fi

    
    _help "$@" "Usage: serve [OPTIONS] [PORT] [DIRECTORY]" "Start a lightweight HTTP server to share files from a directory using Python." && return 0

    local port=8000 host="127.0.0.1" directory="."
    local port_set=false directory_set=false lan_ip


    while (($#)); do
        case $1 in
            -p|--port)
                (($# >= 2)) || { printf 'serve: --port requires a value\n' >&2; return 2; }
                [[ $port_set == false ]] || { printf 'serve: port specified more than once\n' >&2; return 2; }
                port=$2
                port_set=true
                shift 2
                ;;
            -b|--bind)
                (($# >= 2)) || { printf 'serve: --bind requires an address\n' >&2; return 2; }
                [[ -n $2 ]] || { printf 'serve: bind address cannot be empty\n' >&2; return 2; }
                host=$2
                shift 2
                ;;
            -a|--all)
                host="0.0.0.0"
                shift
                ;;
            --)
                shift
                while (($#)); do
                    if [[ $1 =~ ^[0-9]+$ && $port_set == false ]]; then
                        port=$1
                        port_set=true
                    elif [[ $directory_set == false ]]; then
                        directory=$1
                        directory_set=true
                    else
                        printf 'serve: unexpected argument: %s\n' "$1" >&2
                        return 2
                    fi
                    shift
                done
                break
                ;;
            -*)
                printf 'serve: unknown option: %s\n' "$1" >&2
                return 2
                ;;
            *)
                if [[ $1 =~ ^[0-9]+$ && $port_set == false ]]; then
                    port=$1
                    port_set=true
                elif [[ $directory_set == false ]]; then
                    directory=$1
                    directory_set=true
                else
                    printf 'serve: unexpected argument: %s\n' "$1" >&2
                    return 2
                fi
                shift
                ;;
        esac
    done

    [[ $port =~ ^[0-9]{1,5}$ ]] || {
        printf 'serve: port must be an integer from 1 to 65535\n' >&2
        return 2
    }

    port=$((10#$port))
    ((port >= 1 && port <= 65535)) || {
        printf 'serve: port must be an integer from 1 to 65535\n' >&2
        return 2
    }

    _require_command serve python3 || return

    [[ -d $directory ]] || {
        printf 'serve: directory does not exist: %s\n' "$directory" >&2
        return 1
    }

    directory=$(cd -- "$directory" && pwd -P) || {
        printf 'serve: cannot access directory\n' >&2
        return 1
    }

    printf '\nHTTP server starting\n'
    printf '%s\n' '--------------------'
    printf 'Directory: %s\n' "$directory"
    printf 'Address:   http://%s:%s/\n' "$host" "$port"

    if [[ $host == "0.0.0.0" ]]; then
        if command -v hostname >/dev/null 2>&1; then
            lan_ip=$(hostname -I 2>/dev/null | awk '{print $1}')
            [[ -n $lan_ip ]] && printf 'LAN URL:   http://%s:%s/\n' "$lan_ip" "$port"
        fi
    fi

    printf 'Stop with: Ctrl+C\n\n'

    python3 -m http.server "$port" --bind "$host" --directory "$directory"
}

