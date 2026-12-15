#!/bin/bash
#
# Pin GPU work to one GPU, chosen by a fragment of its name: NVIDIA or AMD.
#
#     pin-gpu 4090 raven-server ...    # run one command on the RTX 4090
#     source pin-gpu 3070              # pin the current shell (a script cannot set its caller's environment)
#     pin-gpu largest CMD ...          # or by memory, on NVIDIA: `largest`, `smallest`
#
# NVIDIA: the GPU goes into CUDA_VISIBLE_DEVICES by its UUID, not by an index. Two numberings are in play and they
# do not agree: nvidia-smi enumerates in PCI bus order, CUDA (hence torch) by default fastest first, so on a machine
# with an eGPU and an internal dGPU the two are exactly inverted, and a bus order can change with a driver or kernel
# update. A UUID names the same physical card in every numbering, so none of that matters here.
#
# AMD: the GPU goes into ROCR_VISIBLE_DEVICES, found by its name in rocminfo, the ROCm runtime's own list. By its
# UUID where it has one; an APU reports only the placeholder GPU-XX, and is then given by its position in that list,
# which is the runtime's own numbering. `largest` and `smallest` are refused there: an APU's memory figure is the
# firmware's small carve-out, not what the GPU uses. Tested on an APU (pinning keeps the GPU visible to torch, a
# position past the end hides it); choosing among several AMD GPUs, and the UUID path, have not been tested.
#
# A fragment that matches no GPU, or more than one, is an error listing the GPUs. Matching reads names only: a UUID
# is hex, and a fragment such as 3070 could occur in one. On a machine with neither vendor's tools it does nothing
# but say so: the command runs unpinned, and a sourced call leaves the shell as it was.

# The matchers live in gpu-match.sh, shared with nvidia-underclock. readlink, because on PATH this is a symlink.
# shellcheck source-path=SCRIPTDIR
# shellcheck source=gpu-match.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/gpu-match.sh"
_gpu_match_prog=pin-gpu

_pin_gpu_choice() {  # _pin_gpu_choice WANT: print VARIABLE=VALUE to pin; exit 2 if there is nothing to pin with
    local value
    if command -v nvidia-smi > /dev/null; then
        value=$(_gpu_match_nvidia "$1") && echo "CUDA_VISIBLE_DEVICES=$value"
    elif command -v rocminfo > /dev/null; then
        value=$(_gpu_match_amd "$1") && echo "ROCR_VISIBLE_DEVICES=$value"
    else
        return 2
    fi
}

_pin_gpu_shell() {  # sourced: pin the calling shell. A function, so nothing but the pin is left in the shell.
    local choice status=0
    if [ -z "${1:-}" ]; then
        echo "pin-gpu: which GPU? A fragment of its name (4090), or largest, or smallest" >&2
        status=1
    else
        choice=$(_pin_gpu_choice "$1")
        case $? in
            0) export "${choice?}"; echo "pin-gpu: $choice" ;;
            2) echo "pin-gpu: no NVIDIA or AMD GPU tools here; nothing pinned" >&2 ;;
            *) status=1 ;;
        esac
    fi
    unset -f "${_GPU_MATCH_FUNCTIONS[@]}" _pin_gpu_choice _pin_gpu_shell
    unset _GPU_MATCH_FUNCTIONS _gpu_match_prog
    return $status
}

if [[ ${BASH_SOURCE[0]} != "$0" ]]; then
    _pin_gpu_shell "$@"
    return  # with the function's status
fi

if [ $# -lt 2 ]; then
    echo "usage: pin-gpu GPU COMMAND [ARGS...]    or, to pin this shell: source pin-gpu GPU" >&2
    exit 1
fi
choice=$(_pin_gpu_choice "$1")
case $? in
    0) export "${choice?}" ;;
    2) echo "pin-gpu: no NVIDIA or AMD GPU tools here; running unpinned" >&2 ;;
    *) exit 1 ;;
esac
shift
exec "$@"
