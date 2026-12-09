#!/bin/bash
set -euo pipefail
[[ $# -ge 4 && $# -le 5 && ( $1 == ab || $1 == ba ) ]] || {
    printf '%s\n' 'Uso: capture.sh ab|ba /caminho/wxge-probe vídeo.mp4 nova-pasta [metal|software]' >&2
    exit 64
}
order=$1
probe=$2
source=$3
out=$4
renderer=${5:-metal}
[[ $renderer == metal || $renderer == software ]] || exit 64
mkdir -- "$out"
code=0
"$probe" compare-video "$order" "$renderer" "$source" "$out/videos" > "$out/capture.json" || code=$?
printf '%s\n' "$code" > "$out/capture.exit"
exit "$code"
