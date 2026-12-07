#/usr/bin/env bash

__BASH_FUNCTIONS_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

__bash_functions_load_file() {
    local module="$__BASH_FUNCTIONS_DIR/$1"
    if [[ -f "$module" ]]; then
        source "$module" || printf 'bash-functions: failed to load %s\n' "$module" >&2
    fi
}

__bash_functions_load_file lib/core.sh
__bash_functions_load_file lib/systemd.sh

__bash_functions_modules=(
    help/bhelp.sh
    files/finder.sh
    files/media.sh
    files/archive.sh
    files/fvideo.sh
    system/monitor.sh
    system/processes.sh
    system/packages.sh
    system/ports.sh
    shell/navigation.sh
    shell/history.sh
    shell/network.sh
    system/dashboard.sh
    shell/fhub.sh
    git/git.sh
    system/systemd.sh
    system/cron.sh
)

for __bash_functions_module in "${__bash_functions_modules[@]}"; do
    __bash_functions_load_file "$__bash_functions_module"
done

if [[ $- == *i* ]] && declare -F fh >/dev/null 2>&1 &&
    [[ "${__BASH_FUNCTIONS_FH_BINDING_REGISTERED:-}" != 1 ]]; then
    bind -x '"\C-x\C-r": fh'
    __BASH_FUNCTIONS_FH_BINDING_REGISTERED=1
fi

unset __bash_functions_module __bash_functions_modules
unset -f __bash_functions_load_file
