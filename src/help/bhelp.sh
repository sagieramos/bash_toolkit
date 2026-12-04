bhelp() {
    _help "$@" "Usage: bhelp" \
        "List installed public Bash functions and their descriptions." && return 0

    local function_name help_text description

    __section "Available Bash functions"

    for function_name in "${BASH_FUNCTIONS_PUBLIC[@]}"; do
        if ! declare -F "$function_name" >/dev/null 2>&1; then
            printf '  '
            __yellow "%-34s" "$function_name"
            printf ' %s\n' '[unavailable]'
            continue
        fi

        help_text=$("$function_name" --help 2>/dev/null) || help_text=''

        if [[ -z "$help_text" ]]; then
            description='Description unavailable.'
        else
            description="${help_text#*$'\n'}"
            description="${description%%$'\n'*}"

            [[ "$description" == "$help_text" ]] &&
                description='Description unavailable.'
        fi

        printf '  '
        __cyan "%-34s" "$function_name"
        printf ' %s\n' "$description"
    done
}
