fcd() {
    _help "$@" "Usage: fcd [START_DIR]" "Find a directory with fzf and cd into it." && return 0
    (( $# <= 1 )) || { printf 'Usage: fcd [START_DIR]\n' >&2; return 2; }
    local start_dir="${1:-$HOME}" dir
    [[ -d "$start_dir" ]] || { printf 'fcd: not a directory: %s\n' "$start_dir" >&2; return 2; }
    _require_command fcd fzf find || return

    dir=$(find "$start_dir" -type d -not -path '*/.git/*' 2>/dev/null |
        fzf --preview 'ls -lah -- {}') || return 0
    [[ -n "$dir" ]] && cd -- "$dir"
}

fopen() {
    _help "$@" "Usage: fopen [DIRECTORY]" "Find a file with fzf and open it with the default desktop application." && return 0
    (( $# <= 1 )) || { printf 'Usage: fopen [DIRECTORY]\n' >&2; return 2; }
    local directory="${1:-.}" file
    [[ -d "$directory" ]] || { printf 'fopen: not a directory: %s\n' "$directory" >&2; return 2; }
    _require_command fopen fzf find xdg-open || return

    file=$(find "$directory" -type f 2>/dev/null | fzf --preview 'file -- {}') || return 0
    [[ -n "$file" ]] || return 0
    xdg-open -- "$file" >/dev/null 2>&1 &
}

fedit() {
    _help "$@" "Usage: fedit [DIRECTORY]" "Find a file with fzf and open it in EDITOR (nano fallback)." && return 0
    (( $# <= 1 )) || { printf 'Usage: fedit [DIRECTORY]\n' >&2; return 2; }
    local directory="${1:-.}" file
    [[ -d "$directory" ]] || { printf 'fedit: not a directory: %s\n' "$directory" >&2; return 2; }
    _require_command fedit fzf find "${EDITOR:-nano}" || return

    file=$(find "$directory" -type f 2>/dev/null | fzf --preview 'file -- {}') || return 0
    [[ -n "$file" ]] && "${EDITOR:-nano}" -- "$file"
}

fcopy() {
    _help "$@" "Usage: fcopy [SEARCH_DIR]" "Find a file with fzf and copy its path to the clipboard." && return 0
    (( $# <= 1 )) || { printf 'Usage: fcopy [SEARCH_DIR]\n' >&2; return 2; }
    local directory="${1:-.}" file clipboard_command
    [[ -d "$directory" ]] || { printf 'fcopy: not a directory: %s\n' "$directory" >&2; return 2; }
    _require_command fcopy fzf find || return

    if command -v wl-copy >/dev/null 2>&1; then
        clipboard_command=wl-copy
    elif command -v xclip >/dev/null 2>&1; then
        clipboard_command=xclip
    elif command -v xsel >/dev/null 2>&1; then
        clipboard_command=xsel
    else
        printf 'fcopy: no clipboard tool found (install xclip or wl-clipboard)\n' >&2
        return 127
    fi

    file=$(find "$directory" -type f 2>/dev/null | fzf --preview 'file -- {}') || return 0
    [[ -n "$file" ]] || return 0
    case "$clipboard_command" in
        wl-copy) printf '%s' "$file" | wl-copy ;;
        xclip) printf '%s' "$file" | xclip -selection clipboard ;;
        xsel) printf '%s' "$file" | xsel --clipboard ;;
    esac || return
    printf 'Copied path: %s\n' "$file"
}

ftext() {
    _help "$@" "Usage: ftext PATTERN [DIRECTORY]" "Search file contents with ripgrep, then preview matching lines in fzf." && return 0
    [[ -n "${1:-}" ]] || { printf 'Usage: ftext PATTERN [DIRECTORY]\n' >&2; return 2; }
    (( $# <= 2 )) || { printf 'Usage: ftext PATTERN [DIRECTORY]\n' >&2; return 2; }
    local pattern="$1" directory="${2:-.}" preview_cmd selection
    [[ -d "$directory" ]] || { printf 'ftext: not a directory: %s\n' "$directory" >&2; return 2; }
    _require_command ftext rg fzf || return
    preview_cmd='
        if command -v batcat >/dev/null 2>&1; then
            batcat --color=always --style=numbers --highlight-line {2} -- {1} 2>/dev/null
        elif command -v bat >/dev/null 2>&1; then
            bat --color=always --style=numbers --highlight-line {2} -- {1} 2>/dev/null
        else
            sed -n "{2}p" -- {1}
        fi
    '
    selection=$(rg --line-number --no-heading --color=never --hidden \
        --glob '!.git/**' -- "$pattern" "$directory" |
        fzf --delimiter ':' --preview "$preview_cmd" --preview-window 'right,60%,wrap') || return 0
    [[ -n "$selection" ]] && printf '%s\n' "$selection"
}