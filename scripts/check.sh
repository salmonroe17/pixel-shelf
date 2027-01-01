#!/bin/bash
# Builds, runs the self-checks in a throwaway folder, and draws test pictures of the dock into build/check/.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh debug | grep -E "error|Built"
BIN="build/Pixel Shelf.app/Contents/MacOS/CustomDock"
TMP="$(mktemp -d)"
CUSTOMDOCK_HOME="$TMP" "$BIN" --selftest
rm -rf "$TMP"
mkdir -p build/check
"$BIN" --snapshot build/check/dark.png --mouse 500 --memory --group --popup --settings >/dev/null
"$BIN" --snapshot build/check/light.png --light --mouse 900 >/dev/null
"$BIN" --snapshot build/check/letters.png --icons badge --mouse 300 >/dev/null
"$BIN" --snapshot build/check/tinted.png --icons tint --color "#ff5fa8" >/dev/null
"$BIN" --snapshot build/check/plain.png --smooth --mono --mouse 700 >/dev/null
"$BIN" --snapshot build/check/match.png --style canadaday --match mix >/dev/null
"$BIN" --snapshot build/check/day-mark.png --day-mark >/dev/null
for d in winter spring summer autumn newyear lunarnewyear valentines stpatricks easter earthday mothersday canadaday independence thanksgiving halloween remembrance diwali hanukkah christmas birthday anniversary familyday victoriaday fathersday cincodemayo labourday columbus veterans blackfriday; do
  "$BIN" --snapshot "build/check/design-$d.png" --style "$d" >/dev/null
done
echo "Test pictures are in build/check/"
