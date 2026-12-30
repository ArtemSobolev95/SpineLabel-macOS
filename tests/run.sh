#!/bin/bash
# Tests of the description rules and of the filled-in discs (macOS; on Linux with GNUstep).
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
for pair in SpineLabelRegion:test_region SpineLabelSkip:test_skip; do
  src="../Sources/${pair%%:*}.m"; test="${pair##*:}"
  if [ "$(uname)" = Darwin ]; then
    clang -fobjc-arc -framework Foundation "$src" "$test.m" -o "$OUT/$test"
  else
    clang $(gnustep-config --objc-flags) -I"$(gcc -print-file-name=include)" "$src" "$test.m" $(gnustep-config --base-libs) -lm -o "$OUT/$test"
  fi
  "$OUT/$test"
done
