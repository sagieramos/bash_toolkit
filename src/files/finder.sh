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
    file=$(realpath -- "$file") || return
    xdg-open "$file" >/dev/null 2>&1 &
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
    if [[ ${1-} == -h || ${1-} == --help ]]; then
    cat <<'EOF'
Usage:
  ftext PATTERN [DIRECTORY]

Description:
  Search file contents recursively using ripgrep and browse
  matching lines interactively with fzf.

Arguments:
  PATTERN               Text or regular expression to search for.
  DIRECTORY             Directory to search (default: current directory).

Examples:
  ftext "TODO"
      Find TODO comments in the current directory.

  ftext "function_name" ~/Projects
      Search for function_name in project files.

  ftext "error|warning" /var/log
      Find lines containing error or warning.

  ftext "TODO.*fix" .
      Search using a regular expression.

Dependencies:
  rg (ripgrep), fzf

Optional:
  bat or batcat          Syntax-highlighted file preview.
  sed                    Fallback preview when bat is unavailable.

Notes:
  - Uses regular expressions by default.
  - Hidden files are included.
  - Git metadata directories (.git) are excluded.
  - Matching lines are displayed with their file paths and line numbers.
  - Press Enter to output the selected match.
  - Press Esc to cancel.
EOF
    return 0
    fi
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


fenv() {
    if [[ ${1-} == -h || ${1-} == --help ]]; then
        cat <<'EOF'
Usage:
  fenv [DIRECTORY]

Description:
  Find and manage environment files and their variables interactively.

Arguments:
  DIRECTORY    Directory to search (default: current directory).

Features:
  View         Display the selected environment file.
  Edit         Open the file in EDITOR (nano fallback).
  Add          Add a new environment variable.
  Delete       Select and remove an existing variable.

Examples:
  fenv
  fenv ~/Projects
  fenv ~/Projects/myapp

Dependencies:
  fzf, find, sed, grep, sort, awk

Notes:
  - Searches recursively for .env and .env.* files.
  - Excludes .git and node_modules directories.
  - Existing variables cannot be added twice.
  - Variable values are entered without displaying them.
  - Does not execute or source environment files.
EOF
        return 0
    fi

    _help "$@" "Usage: fenv [DIRECTORY]" "Find and manage environment files and their variables." && return 0

    (( $# <= 1 )) || {
        printf 'Usage: fenv [DIRECTORY]\n' >&2
        return 2
    }

    local directory="${1:-.}" file action
    local key value editor variables

    [[ -d "$directory" ]] || {
        printf 'fenv: not a directory: %s\n' "$directory" >&2
        return 2
    }

    _require_command fenv fzf find sed grep sort awk || return

    file=$(find "$directory" -type f \
        \( -name '.env' -o -name '.env.*' \) \
        -not -path '*/.git/*' \
        -not -path '*/node_modules/*' 2>/dev/null |
        fzf --prompt='Environment file > ' \
            --preview 'sed -E "s/^([^=]+)=.*/\1=[hidden]/" -- {}' \
            --preview-window 'right,50%,wrap') || return 0

    [[ -n "$file" ]] || return 0

    while :; do
        action=$(printf '%s\n' \
            'View' \
            'Edit' \
            'Add variable' \
            'Delete variable' \
            'Exit' |
            fzf --prompt="fenv: $(basename "$file") > " \
                --header="Selected: $file") || return 0

        case "$action" in
            View)
                sed -E 's/^([^=]+)=.*/\1=[hidden]/' "$file" | less
                ;;

            Edit)
                editor="${EDITOR:-nano}"

                command -v -- "$editor" >/dev/null 2>&1 || {
                    printf 'fenv: editor not found: %s\n' "$editor" >&2
                    continue
                }

                "$editor" "$file"
                ;;

            "Add variable")
                read -r -p 'Variable name: ' key || return 0

                [[ "$key" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || {
                    printf 'fenv: invalid variable name\n' >&2
                    continue
                }

                if grep -Eq "^[[:space:]]*(export[[:space:]]+)?${key}[[:space:]]*=" "$file"; then
                    printf 'fenv: variable already exists: %s\n' "$key" >&2
                    continue
                fi

                read -r -s -p "Value for $key: " value || return 0
                printf '\n'

                printf '%s=%s\n' "$key" "$value" >> "$file" || {
                    printf 'fenv: could not update %s\n' "$file" >&2
                    continue
                }

                unset value
                printf 'Added variable: %s\n' "$key"
                ;;

            "Delete variable")
                variables=$(sed -nE \
                    's/^[[:space:]]*(export[[:space:]]+)?([a-zA-Z_][a-zA-Z0-9_]*)[[:space:]]*=.*/\2/p' \
                    "$file" | sort -u)

                [[ -n "$variables" ]] || {
                    printf 'fenv: no variables found\n'
                    continue
                }

                key=$(printf '%s\n' "$variables" |
                    fzf --prompt='Delete variable > ' \
                        --header='Select a variable to remove') || continue

                [[ -n "$key" ]] || continue

                read -r -p "Delete '$key' from $(basename "$file")? [y/N] " value

                [[ "$value" =~ ^[Yy]$ ]] || continue

                sed -i -E \
                    "/^[[:space:]]*(export[[:space:]]+)?${key}[[:space:]]*=/d" \
                    "$file" || {
                    printf 'fenv: could not delete %s\n' "$key" >&2
                    continue
                }

                printf 'Deleted variable: %s\n' "$key"
                ;;

            Exit)
                return 0
                ;;

            *)
                return 0
                ;;
        esac
    done
}

