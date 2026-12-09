#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
output=${1:-"$here/.build"}
mkdir -p "$output"
xcrun -sdk macosx metal -c "$here/Smoke.metal" -o "$output/Smoke.air"
xcrun -sdk macosx metallib "$output/Smoke.air" -o "$output/Smoke.metallib"
