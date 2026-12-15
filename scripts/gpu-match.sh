# shellcheck shell=bash
#
# Choose one GPU by a fragment of its name. Sourced, not run: a library for pin-gpu.sh and nvidia-underclock.sh.
#
#     source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/gpu-match.sh"
#     _gpu_match_prog=pin-gpu          # names the caller in error messages
#     uuid=$(_gpu_match_nvidia 4090)   # or largest, smallest
#
# Matching reads names only, case-insensitively: a UUID is hex, and a fragment such as 3070 could occur in one. A
# fragment that matches no GPU, or more than one, is an error listing the GPUs, on stderr.
#
# Every name defined here starts with _gpu_match_, so that a script sourced into an interactive shell can remove
# them all again: `unset -f` the functions listed in _GPU_MATCH_FUNCTIONS.

_GPU_MATCH_FUNCTIONS=(_gpu_match_nvidia _gpu_match_amd _gpu_match_fail)

_gpu_match_fail() {  # _gpu_match_fail WANT MATCHES NAMES: explain a match that is not exactly one GPU, and fail
    echo "${_gpu_match_prog:-gpu-match}: \"$1\" matches" \
         "$( [ -z "$2" ] && echo no GPU || echo more than one GPU); the GPUs:" >&2
    # One name per line, and a parameter expansion cannot anchor at the start of each line.
    # shellcheck disable=SC2001
    sed 's/^ */  /' <<< "$3" >&2
    return 1
}

_gpu_match_nvidia() {  # _gpu_match_nvidia WANT: print the chosen NVIDIA GPU's UUID; or explain on stderr and fail
    local want=$1 gpus matches
    gpus=$(nvidia-smi --query-gpu=memory.total,uuid,name --format=csv,noheader,nounits) || return 1
    case $want in
        largest) sort -t, -k1,1n <<< "$gpus" | tail -1 | cut -d, -f2 | tr -d ' '; return ;;
        smallest) sort -t, -k1,1n <<< "$gpus" | head -1 | cut -d, -f2 | tr -d ' '; return ;;
    esac
    matches=$(awk -F', ' -v want="$want" 'index(tolower($3), tolower(want)) {print $2}' <<< "$gpus")
    if [ "$(grep -c . <<< "$matches")" -ne 1 ]; then
        _gpu_match_fail "$want" "$matches" "$(cut -d, -f3 <<< "$gpus")"
        return
    fi
    echo "$matches"
}

_gpu_match_amd() {  # _gpu_match_amd WANT: print the chosen AMD GPU's UUID, or its position in rocminfo's list; or fail
    local want=$1 gpus matches uuid
    case $want in
        largest|smallest)
            echo "${_gpu_match_prog:-gpu-match}: \"$want\" works on NVIDIA only; name the AMD GPU by a fragment" \
                 "of its name" >&2
            return 1 ;;
    esac
    # One line per GPU agent: position, UUID, marketing name.
    gpus=$(rocminfo 2>/dev/null | awk '
        /^Agent [0-9]+/ {a++}
        /^ *Marketing Name:/ {sub(/^ *Marketing Name: */, ""); sub(/ *$/, ""); name[a] = $0}
        /^ *Device Type:/ {type[a] = $3}
        /^ *Uuid:/ {uuid[a] = $2}
        END {for (i = 1; i <= a; i++) if (type[i] == "GPU") printf "%d\t%s\t%s\n", g++, uuid[i], name[i]}')
    matches=$(awk -F'\t' -v want="$want" 'index(tolower($3), tolower(want))' <<< "$gpus")
    if [ "$(grep -c . <<< "$matches")" -ne 1 ]; then
        _gpu_match_fail "$want" "$matches" "$(cut -f3 <<< "$gpus")"
        return
    fi
    uuid=$(cut -f2 <<< "$matches")
    if [[ $uuid == GPU-* && $uuid != GPU-XX ]]; then
        echo "$uuid"
    else
        cut -f1 <<< "$matches"
    fi
}
