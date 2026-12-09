#!/bin/bash
set -euo pipefail
[[ $# == 3 && ( $1 == A || $1 == B ) ]] || {
    printf '%s\n' 'Uso: capture.sh A|B /caminho/wxge-probe pasta-de-saída' >&2
    exit 64
}
arm=$1
probe=$2
out=$3
mkdir -p "$out"
[[ ! -e "$out/arm-$arm.json" ]] || { printf '%s\n' 'Use uma pasta vazia para esta execução.' >&2; exit 65; }
capture() {
    local name=$1 code=0
    shift
    "$probe" "$@" > "$out/$name.json" || code=$?
    printf '%s\n' "$code" > "$out/$name.exit"
}
capture "arm-$arm" inspect conservative
capture color color conservative
capture surface surfaces conservative
capture metal metal experimental
for mode in h264 h264LowLatency hevcMain hevcMain10; do
    for res in 1080 1440 2160; do
        capture "$mode-$res" media experimental "$mode" "$res" hardware
    done
done
printf '%s\n' 'Capturas concluídas. Registre separadamente os cenários de desktop, energia e suspensão do roteiro.'
