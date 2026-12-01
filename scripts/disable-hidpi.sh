#!/bin/sh
# Remove custom macOS HiDPI Display Overrides and reset DisplayResolutionEnabled.
# Usage:
#   sudo sh scripts/disable-hidpi.sh                  (lists installed overrides)
#   sudo sh scripts/disable-hidpi.sh --confirm        (removes all custom overrides in /Library/Displays/.../Overrides)

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "Please run with sudo: sudo sh $0 --confirm" >&2
  exit 1
fi

OVR="/Library/Displays/Contents/Resources/Overrides"

if [ "${1:-}" != "--confirm" ]; then
  echo "Installed overrides in $OVR:"
  ls -la "$OVR" 2>/dev/null || echo "  (none)"
  echo ""
  echo "To remove custom overrides and reset DisplayResolutionEnabled, run:"
  echo "  sudo sh $0 --confirm"
  exit 0
fi

if [ -d "$OVR" ]; then
  find "$OVR" -maxdepth 1 -name 'DisplayVendorID-*' -exec rm -rf {} +
  echo "Removed custom DisplayVendorID-* overrides from $OVR."
fi

defaults delete /Library/Preferences/com.apple.windowserver DisplayResolutionEnabled 2>/dev/null || true
echo "Reset DisplayResolutionEnabled. Restart macOS to revert to default display modes."
