#!/bin/bash
# Builds the app, stops any copy that is running, and starts the new one.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh "${1:-release}"
pkill -x CustomDock 2>/dev/null || true
open build/CustomDock.app
echo "Custom Dock is running"
