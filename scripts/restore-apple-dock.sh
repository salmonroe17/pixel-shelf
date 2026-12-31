#!/bin/bash
# Puts Apple's Dock settings back from the newest backup Pixel Shelf saved, then restarts Apple's Dock.
# Usage: scripts/restore-apple-dock.sh [backup.plist]
# For testing only: DOCK_DOMAIN and DOCK_RESTART can point it at a scratch settings domain.
set -euo pipefail
DOMAIN="${DOCK_DOMAIN:-com.apple.dock}"
BACKUPS="${CUSTOMDOCK_HOME:-$HOME/Library/Application Support/CustomDock}/backups"
FILE="${1:-}"
if [ -z "$FILE" ]; then
  FILE="$(ls -1 "$BACKUPS"/apple-dock-*.plist 2>/dev/null | sort | tail -1 || true)"
fi
if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
  echo "No backup found in $BACKUPS"
  exit 1
fi
/usr/bin/plutil -lint "$FILE" >/dev/null
/usr/bin/defaults import "$DOMAIN" "$FILE"
# Importing only adds and replaces. The settings Pixel Shelf writes are removed again if the backup did not have them.
for KEY in autohide autohide-delay; do
  if ! /usr/bin/plutil -extract "$KEY" raw "$FILE" >/dev/null 2>&1; then
    /usr/bin/defaults delete "$DOMAIN" "$KEY" 2>/dev/null || true
  fi
done
if [ "${DOCK_RESTART:-yes}" = "yes" ]; then
  /usr/bin/killall Dock
fi
/usr/bin/defaults delete local.customdock appleDockHiddenByCustomDock 2>/dev/null || true
echo "Restored $DOMAIN from $FILE"
