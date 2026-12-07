
fvideo() {
    if [[ ${1-} == -h || ${1-} == --help ]]; then
        cat <<'EOF'
Usage:
  fvideo [OPTIONS] [DIRECTORY]

Description:
  Find videos with fzf and convert them into messaging-friendly MP4 files.
  Automatically split converted videos that exceed the configured size limit.

Options:
  -p, --profile PROFILE    Conversion profile: messaging, high, or small.
  -m, --max-size MB       Maximum size of each split part (default: 32).
  -o, --output-dir DIR    Directory for split video parts.
  -n, --no-split          Do not split oversized videos.
  -h, --help              Display this help message.

Profiles:
  messaging    Maximum 720p, balanced compression.
  high         Maximum 1080p, better visual quality.
  small        Maximum 480p, stronger compression.

Examples:
  fvideo
  fvideo ~/Downloads
  fvideo --profile high
  fvideo --max-size 25
  fvideo --no-split
  fvideo --output-dir ~/Videos/parts
  fvideo --profile small --max-size 20 ~/Downloads

Conversion:
  Container:    MP4
  Video:        H.264 (AVC)
  Audio:        AAC, stereo, 48 kHz
  Pixel format: yuv420p
  Fast Start:   Enabled

Splitting:
  - Only splits when the converted file exceeds the size limit.
  - Creates a dedicated directory automatically if none is specified.
  - Each part is independently playable.
  - Checks the size of every part and retries if necessary.
  - Keeps the complete converted video as a master copy.

Notes:
  - Original videos are never modified.
  - Converted videos are saved as *_message.mp4.
  - Subtitles and additional audio tracks are not copied.
  - Splitting requires re-encoding and may take additional time.
EOF
        return 0
    fi

    _help "$@" "Usage: fvideo [OPTIONS] [DIRECTORY]" \
        "Find, convert, and split videos for messaging." && return 0

    local directory="."
    local profile="messaging"
    local max_size=32
    local split_enabled=1
    local custom_output_dir=""
    local file output default_output output_dir
    local max_dimension crf scale_filter
    local answer overwrite_flag
    local duration input_size target_bytes segment_time
    local work_dir part part_size largest_size
    local attempt part_count base_name
    local -a parts=()

    while (( $# )); do
        case "$1" in
            -p|--profile)
                (( $# >= 2 )) || {
                    printf 'fvideo: missing profile value.\n' >&2
                    return 2
                }
                profile=$2
                shift 2
                ;;
            -m|--max-size)
                (( $# >= 2 )) || {
                    printf 'fvideo: missing size value.\n' >&2
                    return 2
                }
                [[ $2 =~ ^[1-9][0-9]*$ ]] || {
                    printf 'fvideo: maximum size must be a positive integer in MB.\n' >&2
                    return 2
                }
                max_size=$2
                shift 2
                ;;
            -o|--output-dir)
                (( $# >= 2 )) || {
                    printf 'fvideo: missing output directory.\n' >&2
                    return 2
                }
                custom_output_dir=$2
                shift 2
                ;;
            -n|--no-split)
                split_enabled=0
                shift
                ;;
            --)
                shift
                (( $# <= 1 )) || {
                    printf 'Usage: fvideo [OPTIONS] [DIRECTORY]\n' >&2
                    return 2
                }
                directory="${1:-.}"
                break
                ;;
            -*)
                printf 'fvideo: unknown option: %s\n' "$1" >&2
                printf 'Use fvideo --help for usage.\n' >&2
                return 2
                ;;
            *)
                [[ $directory == "." ]] || {
                    printf 'fvideo: only one directory may be specified.\n' >&2
                    return 2
                }
                directory=$1
                shift
                ;;
        esac
    done

    case "$profile" in
        messaging)
            max_dimension=1280
            crf=27
            ;;
        high)
            max_dimension=1920
            crf=23
            ;;
        small)
            max_dimension=854
            crf=30
            ;;
        *)
            printf 'fvideo: invalid profile: %s\n' "$profile" >&2
            printf 'Choose: messaging, high, or small.\n' >&2
            return 2
            ;;
    esac

    [[ -d "$directory" ]] || {
        printf 'fvideo: not a directory: %s\n' "$directory" >&2
        return 2
    }

    _require_command fvideo fzf find ffmpeg ffprobe stat awk realpath mkdir mv rm basename dirname mktemp || return

    file=$(
        find "$directory" -type f \
            \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.avi' \
               -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.m4v' \
               -o -iname '*.3gp' -o -iname '*.flv' -o -iname '*.wmv' \
               -o -iname '*.mpeg' -o -iname '*.mpg' -o -iname '*.mts' \
               -o -iname '*.m2ts' -o -iname '*.ts' -o -iname '*.ogv' \) \
            -not -path '*/.git/*' \
            -not -path '*/node_modules/*' 2>/dev/null |
            fzf --prompt='Select video > ' \
                --preview 'ffprobe -v error -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels -of compact=p=0:nk=0 -i {} 2>/dev/null' \
                --preview-window 'right,55%,wrap'
    ) || return 0

    [[ -n "$file" ]] || return 0

    file=$(realpath -- "$file") || return 1

    default_output="${file%.*}_message.mp4"

    read -e -r -p "Output file [$default_output]: " output || return 0
    output="${output:-$default_output}"

    case "$output" in
        *.mp4|*.MP4) ;;
        *) output="${output}.mp4" ;;
    esac

    output_dir=$(dirname -- "$output")

    [[ -d "$output_dir" ]] || {
        printf 'fvideo: output directory does not exist: %s\n' "$output_dir" >&2
        return 2
    }

    output="$(realpath -m -- "$output")" || return 1

    overwrite_flag=(-n)

    if [[ -e "$output" ]]; then
        read -r -p "Output exists. Overwrite? [y/N] " answer || return 0
        [[ $answer =~ ^[Yy]$ ]] || return 0
        overwrite_flag=(-y)
    fi

    scale_filter="scale=w=${max_dimension}:h=${max_dimension}:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos"

    printf '\n'
    printf 'Input:       %s\n' "$file"
    printf 'Output:      %s\n' "$output"
    printf 'Profile:     %s\n' "$profile"
    printf 'Video:       H.264 | CRF %s\n' "$crf"
    printf 'Audio:       AAC | 128 kbps | Stereo\n'
    if (( split_enabled )); then
        printf 'Split limit: %s MB per part\n' "$max_size"
    else
        printf 'Splitting:   Disabled\n'
    fi
    printf '\n'

    ffmpeg -hide_banner \
        -i "$file" \
        -map 0:v:0 \
        -map '0:a:0?' \
        -c:v libx264 \
        -preset medium \
        -crf "$crf" \
        -pix_fmt yuv420p \
        -vf "$scale_filter" \
        -c:a aac \
        -b:a 128k \
        -ar 48000 \
        -ac 2 \
        -sn -dn \
        -movflags +faststart \
        "${overwrite_flag[@]}" \
        "$output" || {
            printf '\nfvideo: conversion failed.\n' >&2
            return 1
        }

    local output_size
    output_size=$(stat -c '%s' -- "$output") || return 1

    printf '\nConverted: %s (%.2f MB)\n' \
        "$output" "$(awk -v s="$output_size" 'BEGIN {printf "%.2f", s/1000000}')"

    if (( ! split_enabled )); then
        if (( output_size > max_size * 1000000 )); then
            printf 'Notice: converted video exceeds the %s MB limit.\n' "$max_size"
        fi
        return 0
    fi

    if (( output_size <= max_size * 1000000 )); then
        printf 'The video is within the size limit. No splitting required.\n'
        return 0
    fi

    printf '\nVideo exceeds %s MB. Preparing split parts...\n' "$max_size"

    duration=$(ffprobe -v error \
        -show_entries format=duration \
        -of default=noprint_wrappers=1:nokey=1 "$output") || return 1

    [[ $duration =~ ^[0-9]+([.][0-9]+)?$ ]] || {
        printf 'fvideo: unable to determine video duration.\n' >&2
        return 1
    }

    input_size=$output_size
    target_bytes=$(( max_size * 1000000 * 70 / 100 ))

    # Estimate segment duration with a 30% safety margin.
    segment_time=$(awk -v d="$duration" -v s="$input_size" -v t="$target_bytes" \
        'BEGIN {
            v = d * t / s
            if (v < 1) v = 1
            printf "%.3f", v
        }')

    if [[ -n "$custom_output_dir" ]]; then
        output_dir=$(realpath -m -- "$custom_output_dir") || return 1
    else
        output_dir="${output%.mp4}_parts"
    fi

    base_name=$(basename -- "${output%.mp4}")

    if [[ -e "$output_dir" ]]; then
        if [[ ! -d "$output_dir" ]]; then
            printf 'fvideo: output path exists and is not a directory: %s\n' "$output_dir" >&2
            return 1
        fi

        if find "$output_dir" -maxdepth 1 -type f -name "${base_name}_part_*.mp4" -print -quit | grep -q .; then
            printf 'fvideo: split files already exist in %s. Choose another output directory or move them first.\n' "$output_dir" >&2
            return 1
        fi
    fi

    work_dir=$(mktemp -d) || return 1

    # Retry with shorter segments if any part exceeds the size limit.
    for (( attempt = 1; attempt <= 10; attempt++ )); do
        rm -f -- "$work_dir"/*.mp4
        printf '\nSplitting attempt %s (segment duration: %s seconds)...\n' \
            "$attempt" "$segment_time"

        ffmpeg -hide_banner -loglevel warning \
            -i "$output" \
            -map 0:v:0 \
            -map '0:a:0?' \
            -c:v libx264 \
            -preset medium \
            -crf "$crf" \
            -pix_fmt yuv420p \
            -c:a aac \
            -b:a 128k \
            -ar 48000 \
            -ac 2 \
            -force_key_frames "expr:gte(t,n_forced*${segment_time})" \
            -f segment \
            -segment_time "$segment_time" \
            -segment_format mp4 \
            -reset_timestamps 1 \
            "$work_dir/part_%03d.mp4" || {
                rm -rf -- "$work_dir"
                printf 'fvideo: splitting failed.\n' >&2
                return 1
            }

        parts=("$work_dir"/*.mp4)

        if [[ ! -f ${parts[0]} ]]; then
            rm -rf -- "$work_dir"
            printf 'fvideo: no split files were produced.\n' >&2
            return 1
        fi

        largest_size=0
        part_count=0

        for part in "${parts[@]}"; do
            [[ -f "$part" ]] || continue
            part_size=$(stat -c '%s' -- "$part") || continue
            (( part_count += 1 ))

            if (( part_size > largest_size )); then
                largest_size=$part_size
            fi
        done

        printf 'Generated %s part(s). Largest part: %.2f MB\n' \
            "$part_count" \
            "$(awk -v s="$largest_size" 'BEGIN {printf "%.2f", s/1000000}')"

        if (( largest_size <= max_size * 1000000 )); then
            break
        fi

        # Reduce duration based on the largest part, with extra safety margin.
        segment_time=$(awk -v t="$segment_time" \
            -v max="$((max_size * 1000000))" \
            -v largest="$largest_size" \
            'BEGIN {
                next = t * max / largest * 0.80
                if (next < 0.5) next = 0.5
                printf "%.3f", next
            }')
    done

    if (( largest_size > max_size * 1000000 )); then
        rm -rf -- "$work_dir"
        printf 'fvideo: unable to produce parts below %s MB after 10 attempts.\n' "$max_size" >&2
        printf 'The complete converted video is still available at:\n%s\n' "$output"
        return 1
    fi

    mkdir -p -- "$output_dir" || {
        rm -rf -- "$work_dir"
        return 1
    }

    printf '\nSaving split videos to: %s\n' "$output_dir"

    for part in "${parts[@]}"; do
        [[ -f "$part" ]] || continue

        local part_name destination
        part_name=$(basename -- "$part")
        destination="${output_dir}/${base_name}_${part_name}"

        if [[ -e "$destination" ]]; then
            rm -rf -- "$work_dir"
            printf 'fvideo: destination already exists: %s\n' "$destination" >&2
            return 1
        fi

        mv -- "$part" "$destination" || {
            rm -rf -- "$work_dir"
            printf 'fvideo: failed to move split part: %s\n' "$part" >&2
            return 1
        }

        part_size=$(stat -c '%s' -- "$destination") || continue
        printf '  %-45s %6.2f MB\n' \
            "$part_name" \
            "$(awk -v s="$part_size" 'BEGIN {printf "%.2f", s/1000000}')"
    done

    rm -rf -- "$work_dir"

    printf '\nSplitting complete.\n'
    printf 'Parts directory: %s\n' "$output_dir"
    printf 'Master video:    %s\n' "$output"
}

