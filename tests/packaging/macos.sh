#!/bin/bash
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == x86_64 ]]
dist=${1:-dist}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pkg="$dist/WhateverXe-Graphics-Enhanced-1.0.0.pkg"
uninstaller="$dist/WhateverXe-Graphics-Enhanced-Uninstaller.pkg"
/usr/sbin/pkgutil --expand-full "$pkg" "$work/install"
/usr/sbin/pkgutil --expand-full "$uninstaller" "$work/uninstall"
grep -F 'hostArchitectures="x86_64"' "$work/install/Distribution"
find "$work/install" -name App.zip -print | grep -q App.zip
package_manifest=$(find "$work/install" -name App.manifest -type f)
[[ -f "$package_manifest" ]]
if find "$work" -name '*.kext' -print | grep -q .; then
    printf '%s\n' 'Kernel payload detected' >&2
    exit 1
fi
# Run only on an explicitly designated disposable Intel test machine.
if [[ ${WXGE_INSTALL_SMOKE:-0} == 1 ]]; then
    app='/Applications/WhateverXe Graphics Enhanced.app'
    [[ ! -e "$app" ]]
    sudo /usr/sbin/installer -dumplog -pkg "$pkg" -target /
    codesign --verify --deep --strict "$app"
    cmp "$package_manifest" "$app/Contents/Resources/installation-manifest.txt"
    (
        revision=$(git rev-parse HEAD)
        cd "$app"
        manifest=Contents/Resources/installation-manifest.txt
        [[ $(sed -n '3p' "$manifest") == "$revision" ]]
        grep -Ex 'Main executable before bundle signing SHA-256 [a-f0-9]{64}' "$manifest"
        tail -n +5 "$manifest" | shasum -a 256 -c -
    )
    [[ $(xcrun lipo -archs "$app/Contents/MacOS/wxge-display") == x86_64 ]]
    tests/display/run.sh "$app/Contents/MacOS/wxge-display"
    if root_output=$(sudo "$app/Contents/MacOS/wxge-display" apply test.icc 2>&1); then
        exit 1
    fi
    grep -F 'without sudo' <<< "$root_output"
    "$app/Contents/MacOS/wxge-probe" inspect conservative > "$work/report.json"
    python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["schema"] == 1' "$work/report.json"
    sudo /usr/sbin/installer -dumplog -pkg "$pkg" -target /
    state='/Library/Application Support/io.github.rodrigosalesf.WhateverXeGraphicsEnhanced'
    sudo tail -n 1 "$state/installation.log" | grep -F 'versão idêntica já instalada'
    sudo test ! -e "$state/incoming.app"
    sudo test ! -e "$state/previous.app"
    sudo /usr/sbin/installer -dumplog -pkg "$uninstaller" -target /
    sudo /usr/sbin/installer -dumplog -pkg "$uninstaller" -target /
    [[ ! -e "$app" ]]
fi
