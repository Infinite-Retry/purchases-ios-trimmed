#!/usr/bin/env bash
# Fast compile check of the SDK alone (macOS host, debug); prints the distinct errors.
set -uo pipefail
cd "$(dirname "$0")/.."
swift build --target RevenueCat --scratch-path awe/.build-check 2>&1 | sed $'s/\x1b\\[[0-9;]*m//g' >awe/.build-check.log
grep -E '^/.*: error:|^error: /' awe/.build-check.log | sed "s|$PWD/||" | sort -u >awe/.build-check.errors
if grep -q 'Build complete' awe/.build-check.log; then
  echo "build ok"
else
  echo "build failed: $(wc -l <awe/.build-check.errors | tr -d ' ') errors"
fi
head -"${1:-40}" awe/.build-check.errors | cut -c1-230
