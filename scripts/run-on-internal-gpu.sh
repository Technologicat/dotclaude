#!/bin/bash
#
# Pin CUDA work to the internal dGPU, the smallest GPU by memory: `pin-gpu.sh smallest`, under the name the shell
# functions that start Raven's server source (NEW-MACHINE-SETUP.md). pin-gpu.sh's header explains why it pins by
# UUID, which makes the eGPU and nvidia-smi's bus order irrelevant.
#
#     source run-on-internal-gpu.sh

if ! command -v nvidia-smi > /dev/null; then
    # Not an NVIDIA machine (an AMD GPU, say): there is no eGPU arrangement for this script to handle.
    echo "run-on-internal-gpu.sh: no NVIDIA GPU; nothing to do."
    # `return` ends a sourced script; executed, it fails, and `exit` ends it instead.
    # shellcheck disable=SC2317
    return 0 2>/dev/null || exit 0
fi
# shellcheck source-path=SCRIPTDIR
# shellcheck source=pin-gpu.sh
source "$(dirname "${BASH_SOURCE[0]}")/pin-gpu.sh" smallest
