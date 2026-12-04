fh() {
    _help "$@" "Usage: fh [QUERY...]" "Search Bash history with fzf and place the selection on the command line." && return 0
    [[ $- == *i* ]] || { printf 'fh: must be run from an interactive Bash prompt\n' >&2; return 2; }
    _require_command fh fzf || return

    local selected
    history -a
    selected=$(builtin history |
        sed 's/^[[:space:]]*[0-9]*[[:space:]]*//' |
        awk 'NF && !seen[$0]++' |
        fzf --height=60% --reverse --border --prompt='History > ' \
            --query="${1:-}" --preview='printf "%s\n" {}' --preview-window=down:3:wrap) || return 0

    READLINE_LINE="$selected"
    READLINE_POINT=${#READLINE_LINE}
}