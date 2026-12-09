#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"${CXX:-c++}" -std=c++17 -I core/include -c core/WXCore.cpp -o "$work/core.o"
standard_library=-lstdc++
if [[ $(uname -s) == Darwin ]]; then standard_library=-lc++; fi
"${SWIFTC:-swiftc}" -module-name WXReportContract -I core/include framework/Sources/Report.swift tests/unit/ReportContract.swift \
    "$work/core.o" -Xlinker "$standard_library" -o "$work/report"
"$work/report"
