#!/bin/bash
# Builds build/Pixel Shelf.app. Pass "debug" for a debug build.
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG="${1:-release}"
# The native build system works with the Command Line Tools alone. The default one needs full Xcode.
swift build --build-system native -c "$CONFIG" 2>&1 | grep -E "error|warning:|Compiling|Build complete" || true
BIN="$(swift build --build-system native -c "$CONFIG" --show-bin-path)/CustomDock"
[ -x "$BIN" ] || { echo "Build failed"; exit 1; }
APP="build/Pixel Shelf.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/CustomDock"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/Phosphor.ttf Resources/Phosphor-LICENSE.txt "$APP/Contents/Resources/"
codesign --force --sign - "$APP" >/dev/null 2>&1
echo "Built $APP"
