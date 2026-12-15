#!/bin/bash
#
# Trade GPU speed for fan noise by capping the GPU clock, on NVIDIA. The GPU-side sibling of cpu-powercap.
#
# Usage:
#   nvidia-underclock [enable [MAX_MHZ]] [--gpu FRAGMENT]
#   nvidia-underclock disable [--gpu FRAGMENT]
#   nvidia-underclock watch [INTERVAL_S]
#   Run it as yourself, not under sudo: it asks sudo for the nvidia-smi calls that need root.
#
# `enable` locks the SM clock to the range 210..MAX_MHZ. Which GPUs, and which cap:
#   MAX_MHZ and --gpu   that GPU, at that cap
#   --gpu only          that GPU, at its cap from the config file
#   MAX_MHZ only        every GPU, at that cap
#   neither             every GPU the config file names, at its cap there; the others are left alone, and listed
# `disable` resets the clocks of the one GPU, or of all of them. `watch` prints, every INTERVAL_S seconds (default
# 2) until Ctrl+C, each GPU's SM clock, power draw, temperature and load, whether the clock lock is what is holding
# it back, and every fan the kernel reports. Run it under load to choose a cap: the fan speed is the number to tune
# against, and nvidia-smi does not report it on a laptop, whose fans belong to the machine and not to the GPU.
#
# On the command line a GPU is named as for pin-gpu: by a case-insensitive fragment of its name, which must match
# exactly one GPU here.
#
# The config file is nvidia-underclock.conf beside this script, tracked, which keeps the caps chosen for every card
# in the fleet; ~/.config/nvidia-underclock.conf, if it exists, is read instead. One card per line, its full name
# as nvidia-smi gives it and then the cap in MHz; `#` starts a comment:
#
#     NVIDIA GeForce RTX 4090    1500
#
# Full names, because a fragment would be ambiguous across the fleet: `RTX 4090` is also the start of
# `RTX 4090 Laptop GPU`. A line for a card this machine does not have is skipped.
#
# Power limiting, the obvious tool, is gone: NVIDIA removed it from GeForce cards in driver 530
# (https://github.com/NVIDIA/open-gpu-kernel-modules/issues/483). Capping the clock still cuts the power, but by
# an amount that depends on the load, so a cap is chosen by watching rather than computed.
#
# The clocks a GPU supports: `nvidia-smi -q -d SUPPORTED_CLOCKS`. The memory clock can be locked too
# (`sudo nvidia-smi --lock-memory-clocks=405,6400`); this script leaves it alone. If a cap causes instability,
# PowerMizer's mode may be relevant: `nvidia-settings -q GpuPowerMizerMode`, and `-a "[gpu:0]/GpuPowerMizerMode=1"`
# for maximum performance.
#
# These are runtime settings: a reboot resets the clocks, and the record `watch` reads of the caps set, which lives
# in the runtime directory, goes at the same time.

# shellcheck source-path=SCRIPTDIR
# shellcheck source=gpu-match.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/gpu-match.sh"
_gpu_match_prog=nvidia-underclock

CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/nvidia-underclock.conf"
[ -f "$CONFIG" ] || CONFIG="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/nvidia-underclock.conf"
STATE="${XDG_RUNTIME_DIR:?}/nvidia-underclock.state"  # "UUID MAX_MHZ" per GPU capped since boot
MIN_MHZ=210

usage() {
    sed -n '/^# Usage:/,/^#   Run it as yourself/p' "$(readlink -f "${BASH_SOURCE[0]}")" | sed 's/^# \{0,1\}//' >&2
    exit 2
}

# The config file's caps for the GPUs this machine has: "UUID MAX_MHZ" per line. Lines for other cards are skipped.
config_caps() {
    local gpus line words name mhz
    gpus=$(nvidia-smi --query-gpu=uuid,name --format=csv,noheader) || return 1
    while IFS= read -r line; do
        read -r -a words <<< "${line%%#*}"
        [ ${#words[@]} -eq 0 ] && continue
        mhz=${words[-1]}
        name="${words[*]:0:${#words[@]}-1}"
        if [[ ! $mhz =~ ^[0-9]+$ || -z $name ]]; then
            echo "nvidia-underclock: cannot read \"${words[*]}\" in $CONFIG; want a GPU's name, then MHz" >&2
            return 1
        fi
        awk -F', ' -v name="$name" -v mhz="$mhz" 'tolower($2) == tolower(name) {print $1, mhz}' <<< "$gpus"
    done < "$CONFIG"
}

# The GPUs here that the config file has no cap for, one name per line, given config_caps' output.
uncapped_gpus() {  # uncapped_gpus CAPS
    nvidia-smi --query-gpu=uuid,name --format=csv,noheader |
        awk -F', ' -v caps="$1" 'BEGIN {n = split(caps, c, "\n"); for (i = 1; i <= n; i++) {split(c[i], f, " "); have[f[1]] = 1}}
                                 !($1 in have) {print $2}'
}

indent() {  # indent < LINES: each line indented by two spaces
    local line
    while IFS= read -r line; do echo "  $line"; done
}

gpu_name() {  # gpu_name UUID
    nvidia-smi --query-gpu=name --format=csv,noheader -i "$1"
}

lock() {  # lock UUID MAX_MHZ
    echo "  $(gpu_name "$1"): ${MIN_MHZ}..$2 MHz"
    sudo nvidia-smi --lock-gpu-clocks="$MIN_MHZ,$2" -i "$1" > /dev/null || return 1
    { grep -v "^$1 " "$STATE" 2>/dev/null; echo "$1 $2"; } > "$STATE.new" && mv "$STATE.new" "$STATE"
}

reset() {  # reset UUID
    echo "  $(gpu_name "$1")"
    sudo nvidia-smi --reset-gpu-clocks -i "$1" > /dev/null || return 1
    { grep -v "^$1 " "$STATE" 2>/dev/null || true; } > "$STATE.new" && mv "$STATE.new" "$STATE"
}

watch_gpus() {  # watch_gpus INTERVAL_S
    local uuid mhz name watts temp load capped fans hwmon f
    echo "Caps set by nvidia-underclock since boot:"
    if [ -s "$STATE" ]; then
        while read -r uuid mhz; do echo "  $(gpu_name "$uuid"): ${MIN_MHZ}..$mhz MHz"; done < "$STATE"
    else
        echo "  none"
    fi
    while true; do
        # The fans, from every hwmon device that has any: "device fan1 fan2 ...", in RPM.
        fans=""
        for hwmon in /sys/class/hwmon/hwmon*; do
            compgen -G "$hwmon/fan*_input" > /dev/null || continue
            fans+="  $(cat "$hwmon/name")"
            for f in "$hwmon"/fan*_input; do fans+=" $(cat "$f")"; done
        done
        nvidia-smi --format=csv,noheader,nounits \
                   --query-gpu=name,clocks.sm,power.draw,temperature.gpu,utilization.gpu,clocks_event_reasons.applications_clocks_setting |
            while IFS=, read -r name mhz watts temp load capped; do
                name=${name#NVIDIA }; name=${name#GeForce }
                if [ "${capped# }" = Active ]; then capped="  capped"; else capped=""; fi
                LC_NUMERIC=C printf '%s  %s: %4d MHz %5.1f W %3d °C %3d %%%s\n' \
                       "$(date +%T)" "$name" "$mhz" "$watts" "$temp" "$load" "$capped"
            done
        [ -n "$fans" ] && echo "          fans, RPM:$fans"
        sleep "$1"
    done
}

# Arguments: the action, then a cap or an interval, and --gpu anywhere after the action.
action=${1:-enable}
[ $# -ge 1 ] && shift
number="" fragment=""
while [ $# -gt 0 ]; do
    case $1 in
        --gpu) [ $# -ge 2 ] || usage; fragment=$2; shift 2 ;;
        [0-9]*) [ -z "$number" ] || usage; number=$1; shift ;;
        *) usage ;;
    esac
done

case $action in
    enable)
        if [ -n "$fragment" ]; then
            uuid=$(_gpu_match_nvidia "$fragment") || exit 1
            if [ -z "$number" ]; then
                caps=$(config_caps) || exit 1
                number=$(awk -v u="$uuid" '$1 == u {print $2}' <<< "$caps")
                if [ -z "$number" ]; then
                    echo "nvidia-underclock: no cap for $(gpu_name "$uuid") in $CONFIG; give one in MHz" >&2
                    exit 1
                fi
            fi
            caps="$uuid $number" uncapped=""
        elif [ -n "$number" ]; then
            caps=$(nvidia-smi --query-gpu=uuid --format=csv,noheader | sed "s/\$/ $number/") uncapped=""
        else
            caps=$(config_caps) || exit 1
            uncapped=$(uncapped_gpus "$caps")
            if [ -z "$caps" ]; then
                echo "nvidia-underclock: $CONFIG has no cap for any GPU here; nothing changed. The GPUs:" >&2
                indent <<< "$uncapped" >&2
                exit 1
            fi
        fi
        echo "Enabling NVIDIA underclocking..."
        while read -r uuid mhz; do lock "$uuid" "$mhz" || exit 1; done <<< "$caps"
        if [ -n "$uncapped" ]; then
            echo "No cap in $CONFIG, so left alone:"
            indent <<< "$uncapped"
        fi
        ;;
    disable)
        [ -z "$number" ] || usage
        if [ -n "$fragment" ]; then
            uuids=$(_gpu_match_nvidia "$fragment") || exit 1
        else
            uuids=$(nvidia-smi --query-gpu=uuid --format=csv,noheader)
        fi
        echo "Disabling NVIDIA underclocking..."
        while read -r uuid; do reset "$uuid" || exit 1; done <<< "$uuids"
        ;;
    watch)
        [ -z "$fragment" ] || usage
        watch_gpus "${number:-2}"
        ;;
    *)
        usage
        ;;
esac
