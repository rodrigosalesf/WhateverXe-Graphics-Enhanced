#!/bin/bash
set -euo pipefail
source_dir=$(cd "$(dirname "$0")/.." && pwd -P)
MACOSX_DEPLOYMENT_TARGET=15.0 xcrun --sdk macosx clang -arch x86_64 -fobjc-arc -O2 -Wall -Wextra -Werror \
    -framework Foundation -framework ColorSync -framework CoreGraphics -framework SystemConfiguration \
    "$source_dir/display/main.m" -o "${1:?output binary path required}"
