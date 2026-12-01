#!/bin/sh
# Post-Install Hackintosh System Health Check (Read-Only)
# Works for both MUX (dGPU-only) and MUX-less (Optimus + PrimeBridge) laptops.

echo "================================================================"
echo " macOS Sequoia Hackintosh — System Health Audit (Read-Only)"
echo "================================================================"

echo ""
echo "--- 1) macOS Version & Sealed System Volume (SSV) ---"
sw_vers
diskutil apfs list | grep -E "Name:|Sealed:|APFS Physical Store" | head -n 12

echo ""
echo "--- 2) Active Boot-Args ---"
nvram boot-args 2>/dev/null || echo "(unable to read boot-args)"

echo ""
echo "--- 3) Core Kexts Loaded ---"
kextstat | grep -E "NVRM|NVAccel|PrimeBridge|AirportRTW|BlueToolFixup|RTLBluetooth|AppleALC|RealtekRTL8111|VoodooI2C|SMCBattery|XhciNudge|NVMeFix|Lilu|VirtualSMC" \
  | awk '{printf "  %-48s %s\n", $6, $7}'

echo ""
echo "--- 4) GPU & Display Mode (MUX vs MUX-less / PrimeBridge) ---"
system_profiler SPDisplaysDataType | grep -E "Chipset Model|VRAM|Metal Support|Resolution|UI Looks like|Main Display"
echo ""
echo "  NullMoth flip counters:"
sysctl debug.nvaccel_iop_flip debug.nvaccel_iop_flips debug.nvaccel_iop_ok_h0 debug.nvaccel_iop_fail_h0 2>/dev/null || true
echo ""
echo "  PrimeBridge IORegistry status (MUX-less only):"
ioreg -r -c PrimeBridge 2>/dev/null | grep -E "PrimeMode|ExternalZeroCopyFlip|TargetHz|EffectiveRateHz|GOPWidth|GOPHeight|NVFBWidth|NVFBHeight|PrimeHiDPIScale" || echo "  (PrimeBridge not loaded — normal for MUX dGPU-only laptops)"

echo ""
echo "--- 5) Wi-Fi & Ethernet ---"
networksetup -listallhardwareports | grep -E "Hardware Port|Device" | paste - -

echo ""
echo "--- 6) Bluetooth & Firmware Status ---"
ioreg -l 2>/dev/null | grep -E "RTL-Status|RTLBluetoothFirmware" | head -n 6 || true
system_profiler SPBluetoothDataType 2>/dev/null | grep -E "State:|Chipset:|Firmware Version:|Transport:" | head -n 8

echo ""
echo "--- 7) Audio Devices ---"
system_profiler SPAudioDataType 2>/dev/null | grep -E "^        [^ ]|Output Channels|Input Channels|Transport" | head -n 16

echo ""
echo "--- 8) Sleep / Power Settings (pmset) ---"
pmset -g | grep -E "^\s*(sleep|disksleep|hibernatemode|standby|powernap|proximitywake)"

echo ""
echo "================================================================"
echo " Audit Complete."
echo "================================================================"
