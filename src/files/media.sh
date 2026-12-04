fmpv() {
    _help "$@" "Usage: fmpv [DIRECTORY]" "Find a media file with fzf and play it in mpv." && return 0
    (( $# <= 1 )) || { printf 'Usage: fmpv [DIRECTORY]\n' >&2; return 2; }
    local directory="${1:-.}" file
    [[ -d "$directory" ]] || { printf 'fmpv: not a directory: %s\n' "$directory" >&2; return 2; }
    _require_command fmpv fzf find mpv || return

    file=$(find "$directory" -type f \
        \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.avi' \
           -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.m4v' \
           -o -iname '*.mp3' -o -iname '*.flac' -o -iname '*.wav' \
           -o -iname '*.m4a' -o -iname '*.ogg' -o -iname '*.opus' \) 2>/dev/null |
        fzf --preview 'file -- {}') || return 0
    [[ -n "$file" ]] && mpv -- "$file"
}