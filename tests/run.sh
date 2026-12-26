#!/bin/bash
# Tests of the description rules (macOS; on Linux with GNUstep).
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
if [ "$(uname)" = Darwin ]; then
  clang -fobjc-arc -framework Foundation ../Sources/SpineLabelRegion.m test_region.m -o "$OUT/test"
else
  clang $(gnustep-config --objc-flags) -I"$(gcc -print-file-name=include)" ../Sources/SpineLabelRegion.m test_region.m $(gnustep-config --base-libs) -o "$OUT/test"
fi
"$OUT/test"
