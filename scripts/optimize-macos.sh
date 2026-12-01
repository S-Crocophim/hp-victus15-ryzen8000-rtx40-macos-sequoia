#!/bin/sh
# Post-Install macOS Sequoia Optimizations for AMD Ryzen + NVIDIA RTX Hackintosh
# Usage: sudo sh scripts/optimize-macos.sh

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "Please run with sudo: sudo sh $0" >&2
  exit 1
fi

echo "=== 1) Configuring Safe Power Management (pmset) ==="
# Prevent macOS sleep/hibernation hangs common on AMD Ryzen laptops + NVIDIA dGPU
pmset -a sleep 0
pmset -a disksleep 0
pmset -a hibernatemode 0
pmset -a standby 0
pmset -a autopoweroff 0
pmset -a powernap 0
pmset -a proximitywake 0
pmset -a ttyskeepawake 1
echo "pmset updated (display sleep remains customizable in System Settings -> Lock Screen)."

echo ""
echo "=== 2) Disabling Automatic macOS Major OS Upgrades ==="
# Prevents accidental auto-upgrade to macOS 26 Tahoe (which breaks NullMoth / AirportRTW!)
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool false
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool false
defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool false
echo "Automatic macOS downloads & OS upgrades disabled."

echo ""
echo "=== 3) Optional Tip: Hide Windows NTFS Partitions in macOS ==="
echo "If you dual-boot with Windows on the same NVMe and want to hide Windows volumes from Finder:"
echo "  1. Find your Windows NTFS partition Volume UUID:"
echo "       diskutil list"
echo "       diskutil info /dev/diskXsY | grep 'Volume UUID'"
echo "  2. Append to /etc/fstab (using 'sudo vifs'):"
echo "       UUID=<YOUR-WINDOWS-VOLUME-UUID> none ntfs ro,noauto"
echo ""
echo "=== 4) Active pmset Verification ==="
pmset -g | grep -E "^\s*(sleep|disksleep|hibernatemode|standby|powernap|proximitywake)"
echo "=== DONE! ==="
