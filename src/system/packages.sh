update() {
    _help "$@" "Usage: update" "Run apt update, upgrade, and autoremove." && return 0
    (( $# == 0 )) || { printf 'Usage: update\n' >&2; return 2; }
    _require_command update sudo apt || return
    sudo apt update && sudo apt upgrade -y && sudo apt autoremove -y
}