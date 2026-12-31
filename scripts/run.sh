#!/bin/bash
# Builds the app, stops any copy that is running, and starts the new one.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh "${1:-release}"
pkill -x CustomDock 2>/dev/null || true
# Wait for the old copy to finish closing, or the launch is refused.
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x CustomDock >/dev/null || break; sleep 0.3; done
sleep 0.5
open "build/Pixel Shelf.app" || { sleep 1; open "build/Pixel Shelf.app"; }
echo "Pixel Shelf is running"
