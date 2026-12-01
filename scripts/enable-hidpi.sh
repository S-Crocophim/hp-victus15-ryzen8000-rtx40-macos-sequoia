#!/bin/sh
# Auto-detect connected displays and write native macOS HiDPI Display Overrides
# Usage:
#   sudo sh scripts/enable-hidpi.sh
#   sudo sh scripts/enable-hidpi.sh 0x3aac 0x1 "My Laptop FHD"   (optional manual override)

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "Please run with sudo: sudo sh $0" >&2
  exit 1
fi

OVR="/Library/Displays/Contents/Resources/Overrides"
echo "=== 1) Enabling macOS HiDPI DisplayResolutionEnabled ==="
defaults write /Library/Preferences/com.apple.windowserver DisplayResolutionEnabled -bool true

echo "=== 2) Generating Native HiDPI Display Override Plists ==="
python3 - "$OVR" "${1:-}" "${2:-}" "${3:-}" <<'PYEOF'
import os, plistlib, re, struct, subprocess, sys

ovr = sys.argv[1]
arg_vid = sys.argv[2]
arg_pid = sys.argv[3]
arg_name = sys.argv[4]

# Logical 16:9 resolutions (will generate both 2x Retina backing and 1x logical entries)
logical = [
    (1920, 1080),
    (1600, 900),
    (1440, 810),
    (1280, 720),
    (960,  540),
]

scale_res = []
for w, h in logical:
    # 2x Retina backing pixel dimensions with standard macOS CoreDisplay HiRes flags
    scale_res.append(struct.pack(">IIII", w * 2, h * 2, 0x00000001, 0x00200000))
    scale_res.append(struct.pack(">IIII", w * 2, h * 2, 0x00000009, 0x00A00000))
    # 1x logical dimensions
    scale_res.append(struct.pack(">IIII", w, h, 0x00000001, 0x00200000))

displays = []
if arg_vid and arg_pid:
    vid = int(arg_vid, 0)
    pid = int(arg_pid, 0)
    name = arg_name or f"HiDPI Display ({vid:x}:{pid:x})"
    displays.append((vid, pid, name))
else:
    # Auto-detect connected displays via ioreg
    out = subprocess.check_output(["ioreg", "-lw0", "-r", "-c", "IODisplayConnect"], text=True, errors="ignore")
    # Also scan AppleDisplay / IOFramebuffer children if IODisplayConnect has none
    if "DisplayVendorID" not in out:
        out = subprocess.check_output(["ioreg", "-lw0"], text=True, errors="ignore")
    seen = set()
    blocks = out.split("+-o ")
    for blk in blocks:
        m_v = re.search(r'"DisplayVendorID"\s*=\s*(\d+)', blk)
        m_p = re.search(r'"DisplayProductID"\s*=\s*(\d+)', blk)
        if m_v and m_p:
            vid = int(m_v.group(1))
            pid = int(m_p.group(1))
            if vid == 0 or (vid, pid) in seen:
                continue
            seen.add((vid, pid))
            m_n = re.search(r'"en_US"\s*=\s*"([^"]+)"', blk)
            name = m_n.group(1) if m_n else f"HiDPI Display ({vid:x}:{pid:x})"
            displays.append((vid, pid, name))

if not displays:
    sys.exit(
        "ERROR: Could not auto-detect DisplayVendorID/DisplayProductID from ioreg.\n"
        "Find them manually with:\n"
        "  ioreg -lw0 | grep -E 'DisplayVendorID|DisplayProductID'\n"
        "Then run:\n"
        "  sudo sh scripts/enable-hidpi.sh 0x<VENDOR_HEX> 0x<PRODUCT_HEX> \"Internal FHD\""
    )

written = []
for vid, pid, name in displays:
    d = os.path.join(ovr, f"DisplayVendorID-{vid:x}")
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, f"DisplayProductID-{pid:x}")
    data = {
        "DisplayProductID": pid,
        "DisplayVendorID": vid,
        "DisplayProductName": name,
        "scale-resolutions": scale_res,
    }
    with open(p, "wb") as f:
        plistlib.dump(data, f, sort_keys=True)
    print(f"Wrote {p} for '{name}' (Vendor=0x{vid:x}, Product=0x{pid:x}, {len(scale_res)} entries)")
    written.append(p)

for p in written:
    subprocess.run(["plutil", "-lint", p], check=True)
PYEOF

echo ""
echo "=== DONE! ==="
echo "Next steps:"
echo "  1. Ensure 'nvfbhidpi=1' is in your OpenCore boot-args (for NullMoth/PrimeBridge 2x Retina)."
echo "  2. Reboot macOS."
echo "  3. Use 'sh scripts/hidpi.sh list' and 'sh scripts/hidpi.sh 1920' (or 1600 / 1440) to switch modes safely."
