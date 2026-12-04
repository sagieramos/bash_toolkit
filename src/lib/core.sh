
#!/usr/bin/env bash
#
# core.sh
# Shared utilities for the Bash functions library.
#

# -------------------------------------------------------------------
# Public function registry
# -------------------------------------------------------------------

# Public commands are listed here once for bhelp.
BASH_FUNCTIONS_PUBLIC=(
    bhelp
    fmpv fcd fopen fedit fcopy fcron fhub ftext
    extract backup
    ports myip mem disk fjournal
    fkill update
    mkcd croot ll fh serve
    gs glog gco
    fservice ftimer
)

# -------------------------------------------------------------------
# Colour formatting
# -------------------------------------------------------------------

# Internal ANSI colour variables.
# These are empty when colour output is disabled.

__RESET=''
__BOLD=''
__DIM=''
__RED=''
__GREEN=''
__YELLOW=''
__BLUE=''
__MAGENTA=''
__CYAN=''
__WHITE=''
__GRAY=''

__init_colors() {
    local enabled=0

    # Enable colours only when:
    # - stdout is a terminal
    # - NO_COLOR is not set
    # - TERM is not dumb
    # - BASH_FUNCTIONS_COLOR is not explicitly disabled

    if [[ -t 1 \
        && -z "${NO_COLOR:-}" \
        && "${TERM:-}" != "dumb" \
        && "${BASH_FUNCTIONS_COLOR:-1}" != "0" ]]; then
        enabled=1
    fi

    if (( enabled )); then
        __RESET=$'\033[0m'
        __BOLD=$'\033[1m'
        __DIM=$'\033[2m'

        __RED=$'\033[31m'
        __GREEN=$'\033[32m'
        __YELLOW=$'\033[33m'
        __BLUE=$'\033[34m'
        __MAGENTA=$'\033[35m'
        __CYAN=$'\033[36m'
        __WHITE=$'\033[37m'
        __GRAY=$'\033[90m'
    else
        __RESET=''
        __BOLD=''
        __DIM=''

        __RED=''
        __GREEN=''
        __YELLOW=''
        __BLUE=''
        __MAGENTA=''
        __CYAN=''
        __WHITE=''
        __GRAY=''
    fi
}

# Initialize colours when this file is sourced.
__init_colors

# -------------------------------------------------------------------
# Basic colour output helpers
# -------------------------------------------------------------------

# Usage: __cyan FORMAT [ARGUMENTS...]
__cyan() {
    printf '%s' "$__CYAN"
    printf "$@"
    printf '%s' "$__RESET"
}

__yellow() {
    printf '%s' "$__YELLOW"
    printf "$@"
    printf '%s' "$__RESET"
}

__green() {
    printf '%s' "$__GREEN"
    printf "$@"
    printf '%s' "$__RESET"
}

__red() {
    printf '%s' "$__RED"
    printf "$@"
    printf '%s' "$__RESET"
}

__blue() {
    printf '%s' "$__BLUE"
    printf "$@"
    printf '%s' "$__RESET"
}

__magenta() {
    printf '%s' "$__MAGENTA"
    printf "$@"
    printf '%s' "$__RESET"
}

__gray() {
    printf '%s' "$__GRAY"
    printf "$@"
    printf '%s' "$__RESET"
}

# -------------------------------------------------------------------
# Formatted messages
# -------------------------------------------------------------------

__info() {
    printf '%s[INFO]%s %s\n' \
        "$__CYAN" "$__RESET" "$*"
}

__success() {
    printf '%s[OK]%s %s\n' \
        "$__GREEN" "$__RESET" "$*"
}

__warn() {
    printf '%s[WARN]%s %s\n' \
        "$__YELLOW" "$__RESET" "$*"
}

__error() {
    printf '%s[ERROR]%s %s\n' \
        "$__RED" "$__RESET" "$*" >&2
}

# -------------------------------------------------------------------
# Section headings
# -------------------------------------------------------------------

__section() {
    printf '\n%s%s%s\n' \
        "$__BOLD$__CYAN" "$*" "$__RESET"
}

# -------------------------------------------------------------------
# Help utility
# -------------------------------------------------------------------

# Usage:
#   _help "$@" "Usage: function_name" "Description."
#
# Returns:
#   0 when -h or --help is supplied.
#   1 otherwise.
#
# Example:
#   _help "$@" "Usage: fcd [directory]" \
#       "Find a directory with fzf and cd into it." && return 0

_help() {
    [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]] || return 1

    shift
    printf '%s\n' "$@"
}

# -------------------------------------------------------------------
# Dependency checker
# -------------------------------------------------------------------

# Usage:
#   _require_command function_name command1 command2 ...
#
# Returns:
#   0 when all dependencies are available.
#   127 when a required command is missing.

_require_command() {
    local function_name="${1:-unknown}"
    shift || return 2

    local dependency

    for dependency in "$@"; do
        if ! command -v "$dependency" >/dev/null 2>&1; then
            __error "$function_name: required command not found: $dependency"
            return 127
        fi
    done
}

