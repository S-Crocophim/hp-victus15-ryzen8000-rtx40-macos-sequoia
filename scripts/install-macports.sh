#!/bin/sh
# Install official notarized MacPorts for macOS 15 Sequoia (x86_64)
# Recommended alternative on x86_64 macOS Sequoia where newer Homebrew builds drop Intel/x86_64 support.
# Usage: sudo sh scripts/install-macports.sh

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "Please run with sudo: sudo sh $0" >&2
  exit 1
fi

REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || id -un)}"
HOME_DIR="$(dscl . -read "/Users/$REAL_USER" NFSHomeDirectory 2>/dev/null | awk '{print $2}')"
[ -n "$HOME_DIR" ] || HOME_DIR="/Users/$REAL_USER"
PKG="/tmp/MacPorts-15-Sequoia.pkg"

echo "=== 1) Fetching Latest Official MacPorts for macOS 15 Sequoia ==="
URL=$(curl -fsSL https://api.github.com/repos/macports/macports-base/releases/latest | python3 -c '
import sys, json
r = json.load(sys.stdin)
for a in r.get("assets", []):
    if a["name"].endswith("-15-Sequoia.pkg"):
        print(a["browser_download_url"])
        break
')
if [ -z "$URL" ]; then
  echo "ABORT: Could not locate 15-Sequoia.pkg in latest MacPorts GitHub release!" >&2
  exit 1
fi

echo "Downloading: $URL"
curl -fL --progress-bar -o "$PKG" "$URL"
shasum -a 256 "$PKG"

echo ""
echo "=== 2) Verifying Apple Developer Signature ==="
pkgutil --check-signature "$PKG"

echo ""
echo "=== 3) Installing MacPorts into /opt/local ==="
installer -pkg "$PKG" -target /
rm -f "$PKG"

echo ""
echo "=== 4) Ensuring /opt/local/bin in $HOME_DIR/.zprofile ==="
ZPROF="$HOME_DIR/.zprofile"
if [ ! -f "$ZPROF" ] || ! grep -q '/opt/local/bin' "$ZPROF"; then
  printf '\n# MacPorts\nexport PATH="/opt/local/bin:/opt/local/sbin:$PATH"\n' >> "$ZPROF"
  chown "$REAL_USER:staff" "$ZPROF"
fi

echo ""
echo "=== 5) Syncing MacPorts Port Tree (selfupdate) ==="
/opt/local/bin/port selfupdate
/opt/local/bin/port version
echo ""
echo "=== MACPORTS INSTALLED & READY! ==="
echo "Open a new Terminal window (or run: export PATH=\"/opt/local/bin:/opt/local/sbin:\$PATH\")"
echo "Example: sudo port install git wget htop jq fastfetch"
