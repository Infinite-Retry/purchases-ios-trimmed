#!/usr/bin/env bash
# Links awe/SizeProbe (every SDK call AWE makes) against this checkout the way the app links it, and reports what survives.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
build="${1:-$here/.build}"

swift build --package-path "$here/SizeProbe" -c release --triple arm64-apple-ios18.0 \
  --sdk "$(xcrun --sdk iphoneos --show-sdk-path)" --scratch-path "$build" >"$build.log" 2>&1 || {
  grep -A6 ' error:' "$build.log" >&2
  exit 1
}

probe="$build/out/Products/Release-iphoneos/SizeProbe"
strip -x -o "$probe.stripped" "$probe"
size -m "$probe" | grep -E '^Segment __(TEXT|DATA_CONST|DATA):'
echo "stripped binary: $(wc -c <"$probe.stripped" | tr -d ' ') bytes"
"$here/size_by_directory.py" "$probe"
