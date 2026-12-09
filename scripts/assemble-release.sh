#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { printf '%s\n' 'macOS e Xcode são necessários.' >&2; exit 69; }
for tool in xcodebuild xcrun pkgbuild productbuild pkgutil codesign plutil; do command -v "$tool"; done
xcodebuild -version
sdk=$(xcrun --sdk macosx --show-sdk-path)
export SDKROOT="$sdk" MACOSX_DEPLOYMENT_TARGET=15.0
version=1.0.0
bundle='WhateverXe Graphics Enhanced.app'
id=io.github.rodrigosalesf.WhateverXeGraphicsEnhanced
app_identity=${APP_SIGN_IDENTITY:--}
pkg_identity=${PKG_SIGN_IDENTITY:-}
output=${1:-"$PWD/dist"}
mkdir -p "$output"
output=$(cd "$output" && pwd -P)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
dist="$work/distribution"
mkdir "$dist"

xcrun swift build --arch x86_64 -c release
bin=$(xcrun swift build --arch x86_64 -c release --show-bin-path)
app="$work/$bundle"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp app/Info.plist "$app/Contents/Info.plist"
for binary in WhateverXeGraphicsEnhanced wxge-probe; do
    [[ $(xcrun lipo -archs "$bin/$binary") == x86_64 ]]
    install -m 0755 "$bin/$binary" "$app/Contents/MacOS/$binary"
done
scripts/build-display.sh "$app/Contents/MacOS/wxge-display"
plutil -lint "$app/Contents/Info.plist"
codesign --force --options runtime --sign "$app_identity" --identifier "$id.probe" "$app/Contents/MacOS/wxge-probe"
codesign --force --options runtime --sign "$app_identity" --identifier "$id.display" "$app/Contents/MacOS/wxge-display"
(
    printf 'Bundle %s\nVersion %s\n' "$id" "$version"
    git rev-parse HEAD
    cd "$app"
    # The bundle signature seals this manifest through the main executable.
    # Use the pre-signing executable digest as a build identifier for reinstalls.
    printf 'Main executable before bundle signing SHA-256 %s\n' \
        "$(shasum -a 256 Contents/MacOS/WhateverXeGraphicsEnhanced | awk '{print $1}')"
    shasum -a 256 Contents/Info.plist Contents/MacOS/wxge-probe Contents/MacOS/wxge-display
) > "$app/Contents/Resources/installation-manifest.txt"
codesign --force --options runtime --sign "$app_identity" "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$dist/WhateverXe-Graphics-Enhanced-app.zip"

entry() {
    local file=$1 body=$2
    { printf '#!/bin/bash\nset -euo pipefail\nexport PATH=/usr/bin:/bin:/usr/sbin:/sbin\n'; cat installer/transaction.sh "$body"; } > "$file"
    chmod 0755 "$file"
}

build_product() {
    local name=$1 suffix=$2
    local identifier=$id.$suffix
    local unsigned="$work/$suffix.pkg"
    local distribution="$work/$suffix.xml"
    local -a signing=()
    if [[ -n "$pkg_identity" ]]; then signing=(--sign "$pkg_identity"); fi
    pkgbuild --nopayload --scripts "$work/$suffix" --identifier "$identifier" --version "$version" "$unsigned"
    cat > "$distribution" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
  <title>WhateverXe Graphics Enhanced</title>
  <options customize="never" rootVolumeOnly="true" hostArchitectures="x86_64"/>
  <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
  <choices-outline><line choice="main"/></choices-outline>
  <choice id="main" visible="false" enabled="false"><pkg-ref id="$identifier"/></choice>
  <pkg-ref id="$identifier" version="$version">$suffix.pkg</pkg-ref>
</installer-gui-script>
XML
    # macOS ships Bash 3.2, where an empty array and nounset interact.
    if [[ -n "$pkg_identity" ]]; then
        productbuild "${signing[@]}" --distribution "$distribution" --package-path "$work" "$dist/$name"
    else
        productbuild --distribution "$distribution" --package-path "$work" "$dist/$name"
    fi
}

mkdir "$work/install" "$work/uninstall"
entry "$work/install/postinstall" installer/install.entry
entry "$work/uninstall/postinstall" installer/uninstall.entry
entry "$dist/wxge-recovery.sh" installer/recover.entry
cp "$dist/WhateverXe-Graphics-Enhanced-app.zip" "$work/install/App.zip"
cp "$app/Contents/Resources/installation-manifest.txt" "$work/install/App.manifest"
shasum -a 256 "$work/install/App.zip" | awk '{ print $1 }' > "$work/install/App.sha256"
build_product "WhateverXe-Graphics-Enhanced-$version.pkg" install
build_product 'WhateverXe-Graphics-Enhanced-Uninstaller.pkg' uninstall
cp docs/{RELEASE-NOTES,COMPATIBILITY,INSTALLATION,RECOVERY,KNOWN-ISSUES,TEST-REPORT,PERFORMANCE-REPORT,ENGINEERING-QUALITY,RESEARCH-INDEX,FEASIBILITY,ACTIVE-FEATURES,INTEGRATION-CONTRACTS,DISPLAY-COLOR}.md "$dist/"
mkdir -p "$work/references/docs"
cp -R research "$work/references/research"
cp docs/{RESEARCH-INDEX,COMPATIBILITY,INTEGRATION-CONTRACTS,PERFORMANCE-REPORT}.md "$work/references/docs/"
ditto -c -k "$work/references" "$dist/WhateverXe-Graphics-Enhanced-research.zip"
python3 tools/sbom.py "$dist"
(
    cd "$dist"
    shasum -a 256 -- ./*.pkg ./*.zip ./*.md ./wxge-recovery.sh ./SBOM.json > SHA256SUMS.txt
    shasum -a 256 -c SHA256SUMS.txt
)

for artifact in "$dist"/*; do
    mv -f "$artifact" "$output/"
done
