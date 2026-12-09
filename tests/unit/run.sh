#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
flags=(-std=c++17 -Wall -Wextra -Wpedantic -Werror)
if [[ ${SANITIZE:-0} == 1 ]]; then
    flags+=("-fsanitize=address,undefined" -fno-omit-frame-pointer -g)
fi
"${CXX:-c++}" "${flags[@]}" -I core/include core/WXCore.cpp tests/unit/core.cpp -o "$tmp/core"
"$tmp/core"
