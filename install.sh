#!/usr/bin/env bash
set -o nounset

usage() {
    cat <<'EOF'
Usage: install.sh [--prefix DIR] [--uninstall] [--help]

Install the Bash function library into ~/.bash_functions, or a custom directory.
Options:
  --prefix DIR  Installation directory (default: ~/.bash_functions)
  --uninstall  Remove the selected installation and its exact .bashrc loader line
  -h, --help   Show this help
EOF
}

prefix="$HOME/.bash_functions"
uninstall=false
while (($#)); do
    case "$1" in
        --prefix)
            (($# >= 2)) || { printf 'install.sh: --prefix requires a directory\n' >&2; exit 2; }
            prefix="$2"
            shift 2
            ;;
        --uninstall) uninstall=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'install.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ -n "$prefix" ]] || { printf 'install.sh: prefix must not be empty\n' >&2; exit 2; }
case "$prefix" in
    /*) ;;
    *) prefix="$PWD/$prefix" ;;
esac
[[ "$prefix" != / && "$prefix" != "$HOME" ]] || {
    printf 'install.sh: refusing unsafe installation directory: %s\n' "$prefix" >&2
    exit 2
}
bashrc="$HOME/.bashrc"
loader_line='[[ -f "$HOME/.bash_functions/load.sh" ]] && source "$HOME/.bash_functions/load.sh"'
loader_was_present=false
if [[ -f "$bashrc" ]] && grep -Fqx -- "$loader_line" "$bashrc"; then
    loader_was_present=true
fi

remove_loader_line() {
    [[ -f "$bashrc" ]] || return 0
    local temporary
    temporary=$(mktemp "${bashrc}.XXXXXX") || return 1
    awk -v line="$loader_line" '$0 != line { print }' "$bashrc" > "$temporary" || {
        rm -f -- "$temporary"
        return 1
    }
    chmod --reference="$bashrc" "$temporary" 2>/dev/null || true
    mv -- "$temporary" "$bashrc"
}

if [[ "$uninstall" == true ]]; then
    if [[ -e "$prefix" ]]; then
        rm -rf -- "$prefix" || { printf 'install.sh: could not remove %s\n' "$prefix" >&2; exit 1; }
    fi
    if [[ "$prefix" == "$HOME/.bash_functions" ]]; then
        remove_loader_line || { printf 'install.sh: could not update %s\n' "$bashrc" >&2; exit 1; }
    fi
    printf 'Uninstalled Bash functions from %s\n' "$prefix"
    exit 0
fi

source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
[[ -d "$source_dir" && -f "$source_dir/src/load.sh" ]] || {
    printf 'install.sh: source directory or src/load.sh is missing\n' >&2
    exit 1
}

parent="$(dirname -- "$prefix")"
mkdir -p -- "$parent" || { printf 'install.sh: could not create %s\n' "$parent" >&2; exit 1; }
stage=$(mktemp -d "$parent/.bash-functions-stage.XXXXXX") || {
    printf 'install.sh: could not create a staging directory\n' >&2
    exit 1
}
old_path=''
cleanup() {
    [[ -z "$stage" || ! -e "$stage" ]] || rm -rf -- "$stage"
}
trap cleanup EXIT

cp -a -- "$source_dir/." "$stage/" || { printf 'install.sh: staging copy failed\n' >&2; exit 1; }
[[ -f "$stage/src/load.sh" ]] || { printf 'install.sh: staged loader is missing\n' >&2; exit 1; }
printf '%s\n' \
    '#!/usr/bin/env bash' \
    'source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/src/load.sh"' \
    > "$stage/load.sh" || { printf 'install.sh: could not create the startup loader\n' >&2; exit 1; }

backup_path=''
if [[ -e "$prefix" ]]; then
    timestamp="$(date +%Y%m%d-%H%M%S)"
    backup_path="${prefix}.backup.${timestamp}"
    suffix=0
    while [[ -e "$backup_path" ]]; do
        ((suffix += 1))
        backup_path="${prefix}.backup.${timestamp}.${suffix}"
    done
    cp -a -- "$prefix" "$backup_path" || { printf 'install.sh: backup failed; existing installation was kept\n' >&2; exit 1; }
    old_path="${prefix}.previous.$$"
    while [[ -e "$old_path" ]]; do old_path="${prefix}.previous.$RANDOM"; done
    mv -- "$prefix" "$old_path" || { printf 'install.sh: could not move the existing installation\n' >&2; exit 1; }
fi

if ! mv -- "$stage" "$prefix"; then
    if [[ -n "$old_path" && -e "$old_path" ]]; then
        mv -- "$old_path" "$prefix" || printf 'install.sh: rollback failed; old files remain at %s\n' "$old_path" >&2
        old_path=''
    fi
    printf 'install.sh: could not activate staged installation\n' >&2
    exit 1
fi
stage=''
rollback_install() {
    if [[ -n "$old_path" && -e "$old_path" ]]; then
        rm -rf -- "$prefix"
        if mv -- "$old_path" "$prefix"; then
            old_path=''
        else
            printf 'install.sh: rollback failed; old files remain at %s\n' "$old_path" >&2
            old_path=''
        fi
    else
        rm -rf -- "$prefix"
    fi
}

if [[ "$prefix" == "$HOME/.bash_functions" ]] && [[ "$loader_was_present" != true ]]; then
    if ! mkdir -p -- "$(dirname -- "$bashrc")"; then
        printf 'install.sh: could not create the home directory\n' >&2
        rollback_install
        exit 1
    fi
    if [[ -f "$bashrc" && -s "$bashrc" ]] && [[ "$(tail -c 1 "$bashrc" | wc -l)" -eq 0 ]]; then
        if ! printf '\n' >> "$bashrc"; then
            printf 'install.sh: could not update %s\n' "$bashrc" >&2
            rollback_install
            exit 1
        fi
    fi
    if ! printf '%s\n' "$loader_line" >> "$bashrc"; then
        printf 'install.sh: could not update %s\n' "$bashrc" >&2
        remove_loader_line || true
        rollback_install
        exit 1
    fi
fi

if [[ -n "$old_path" ]]; then
    rm -rf -- "$old_path" || printf 'install.sh: warning: old installation remains at %s\n' "$old_path" >&2
    old_path=''
fi

printf 'Installed Bash functions to %s\n' "$prefix"
if [[ "$prefix" == "$HOME/.bash_functions" ]]; then
    printf 'Reload with: source "$HOME/.bashrc" (or start a new Bash session).\n'
else
    printf 'Load manually with: source "%s/src/load.sh"\n' "$prefix"
fi
[[ -z "$backup_path" ]] || printf 'Previous installation backed up to %s\n' "$backup_path"