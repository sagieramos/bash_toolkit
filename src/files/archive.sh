extract() {
    _help "$@" "Usage: extract ARCHIVE" "Extract a supported tar, zip, 7z, rar, gzip, or bzip2 archive." && return 0
    (( $# == 1 )) && [[ -f "$1" ]] || { printf 'Usage: extract ARCHIVE\n' >&2; return 2; }

    case "$1" in
        *.tar.gz|*.tgz) _require_command extract tar && tar -xzf -- "$1" ;;
        *.tar.bz2|*.tbz2) _require_command extract tar && tar -xjf -- "$1" ;;
        *.tar.xz) _require_command extract tar && tar -xJf -- "$1" ;;
        *.tar) _require_command extract tar && tar -xf -- "$1" ;;
        *.zip) _require_command extract unzip && unzip -- "$1" ;;
        *.7z) _require_command extract 7z && 7z x -- "$1" ;;
        *.rar) _require_command extract unrar && unrar x -- "$1" ;;
        *.gz) _require_command extract gunzip && gunzip -- "$1" ;;
        *.bz2) _require_command extract bunzip2 && bunzip2 -- "$1" ;;
        *) printf 'extract: unsupported archive: %s\n' "$1" >&2; return 1 ;;
    esac
}

backup() {
    _help "$@" "Usage: backup FILE_OR_DIRECTORY" "Create a timestamped .bak copy of a file or directory." && return 0
    (( $# == 1 )) && [[ -e "$1" ]] || { printf 'Usage: backup FILE_OR_DIRECTORY\n' >&2; return 2; }

    local destination="${1}.$(date +%Y%m%d-%H%M%S).bak"
    cp -a -- "$1" "$destination" && printf 'Backup created: %s\n' "$destination"
}