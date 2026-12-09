#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 tests/display/fixtures.py "$tmp"
if [[ $# == 1 ]]; then
    display=$1
    "$display" validate "$tmp/valid.icc"
    if "$display" validate "$tmp/truncated.icc" > "$tmp/rejected.log" 2>&1; then
        exit 1
    fi
    grep -F 'profile rejected' "$tmp/rejected.log"
    ln -s "$tmp/valid.icc" "$tmp/symlink.icc"
    if "$display" validate "$tmp/symlink.icc"; then
        exit 1
    fi
    exit
fi
flags=(-std=c11 -Wall -Wextra -Wpedantic -Werror)
if [[ ${SANITIZE:-0} == 1 ]]; then
    flags+=("-fsanitize=address,undefined" -fno-omit-frame-pointer -g)
fi
"${CC:-cc}" "${flags[@]}" -I display tests/display/icc.c -o "$tmp/icc"
for profile in "$tmp"/*.icc; do
    expected=invalid
    if [[ $profile == "$tmp/valid.icc" ]]; then expected=valid; fi
    "$tmp/icc" "$profile" "$expected"
done
