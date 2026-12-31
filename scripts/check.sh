#!/bin/bash
# Builds, runs the self-checks in a throwaway folder, and draws test pictures of the dock into build/check/.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh debug | grep -E "error|Built" || true
BIN=build/CustomDock.app/Contents/MacOS/CustomDock
TMP="$(mktemp -d)"
CUSTOMDOCK_HOME="$TMP" "$BIN" --selftest
rm -rf "$TMP"
mkdir -p build/check
"$BIN" --snapshot build/check/dark.png --mouse 500 --memory --popup --settings >/dev/null
"$BIN" --snapshot build/check/light.png --light --mouse 900 >/dev/null
echo "Test pictures are in build/check/"
