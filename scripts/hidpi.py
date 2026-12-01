#!/usr/bin/env python3
"""Safe macOS SkyLight Retina (2x HiDPI) Display Mode Switcher.

Features:
  - Lists all available 2x HiDPI and native 1x LoDPI modes on the main display.
  - Switches live via CoreGraphics/SkyLight private APIs.
  - 15-second safety auto-revert reading directly from /dev/tty so a blank or
    garbled display automatically recovers without a reboot.

Usage:
  sh scripts/hidpi.sh list
  sh scripts/hidpi.sh 1920     # 1920x1080 2x Retina (4K UHD -> 1080p downscale)
  sh scripts/hidpi.sh 1600     # 1600x900  2x Retina
  sh scripts/hidpi.sh 1440     # 1440x810  2x Retina
  sh scripts/hidpi.sh 1280     # 1280x720  2x Retina
  sh scripts/hidpi.sh id:20    # Switch by exact SkyLight mode ID
  sh scripts/hidpi.sh off      # Back to native 1x LoDPI permanently
"""

import ctypes
import select
import struct
import sys

sl = ctypes.CDLL("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight")
cg = ctypes.CDLL("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics")
cg.CGMainDisplayID.restype = ctypes.c_uint32
sl.CGSGetCurrentDisplayMode.argtypes = [ctypes.c_uint32, ctypes.POINTER(ctypes.c_int)]
sl.CGSGetNumberOfDisplayModes.argtypes = [ctypes.c_uint32, ctypes.POINTER(ctypes.c_int)]
sl.CGSGetDisplayModeDescriptionOfLength.argtypes = [
    ctypes.c_uint32, ctypes.c_int, ctypes.c_void_p, ctypes.c_int
]
sl.CGSBeginDisplayConfiguration.argtypes = [ctypes.POINTER(ctypes.c_void_p)]
sl.CGSConfigureDisplayMode.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int]
sl.CGSCompleteDisplayConfiguration.argtypes = [ctypes.c_void_p, ctypes.c_uint32]

did = cg.CGMainDisplayID()
cur = ctypes.c_int(-1)
sl.CGSGetCurrentDisplayMode(did, ctypes.byref(cur))

cnt = ctypes.c_int(0)
sl.CGSGetNumberOfDisplayModes(did, ctypes.byref(cnt))

buf = ctypes.create_string_buffer(256)
modes = []
for i in range(cnt.value):
    ctypes.memset(buf, 0, 256)
    sl.CGSGetDisplayModeDescriptionOfLength(did, i, buf, 212)
    raw = buf.raw[:212]
    mid, flags, w, h, depth, pitch, bpp, bpc, spp, hz = struct.unpack_from("<10I", raw, 0)
    scale = round(struct.unpack_from("<f", raw, 208)[0], 1)
    modes.append((mid, w, h, scale, hz, pitch, flags))


def switch_mode(target_id: int, permanent: bool = False) -> None:
    cfg = ctypes.c_void_p()
    rc = sl.CGSBeginDisplayConfiguration(ctypes.byref(cfg))
    if rc != 0:
        sys.exit(f"CGSBeginDisplayConfiguration failed: {rc}")
    rc = sl.CGSConfigureDisplayMode(cfg, did, target_id)
    if rc != 0:
        sys.exit(f"CGSConfigureDisplayMode({target_id}) failed: {rc}")
    # 1 = kCGConfigureForSession, 2 = kCGConfigurePermanently
    rc = sl.CGSCompleteDisplayConfiguration(cfg, 2 if permanent else 1)
    if rc != 0:
        sys.exit(f"CGSCompleteDisplayConfiguration failed: {rc}")


arg = sys.argv[1] if len(sys.argv) > 1 else "list"

# Detect highest 1x resolution as native panel fallback for "off"
lodpi_modes = [m for m in modes if m[3] == 1.0]
native_1x = max(lodpi_modes, key=lambda m: (m[1] * m[2], m[4])) if lodpi_modes else None

if arg == "list":
    print(f"Main Display 0x{did:x} (current mode id={cur.value}):")
    for mid, w, h, scale, hz, pitch, flags in modes:
        is_native_1x = native_1x and (w == native_1x[1] and h == native_1x[2] and scale == 1.0)
        if scale == 2.0 or is_native_1x or mid == cur.value:
            mark = " <-- ACTIVE" if mid == cur.value else ""
            pw = pitch // 4
            ph = int(h * scale)
            kind = "HiDPI Retina" if scale == 2.0 else "LoDPI"
            print(
                f"  id={mid:2d}  {w:4d}x{h:<4d}  {scale:.0f}x "
                f"({kind}, scanout {pw}x{ph}) @ {hz}Hz{mark}"
            )
    print("\nUsage:")
    print("  sh scripts/hidpi.sh 1920   # 1920x1080 2x Retina (4K->1080p exact 2x2)")
    print("  sh scripts/hidpi.sh 1600   # 1600x900  2x Retina")
    print("  sh scripts/hidpi.sh 1440   # 1440x810  2x Retina (great for 15.6\" laptops)")
    print("  sh scripts/hidpi.sh 1280   # 1280x720  2x Retina")
    print("  sh scripts/hidpi.sh id:N   # Switch to exact mode id=N")
    print("  sh scripts/hidpi.sh off    # Revert permanently to native 1x LoDPI")
    sys.exit(0)

target = None
if arg.startswith("id:"):
    want_id = int(arg.split(":", 1)[1])
    matches = [m for m in modes if m[0] == want_id]
    if not matches:
        sys.exit(f"Mode id={want_id} not found on display 0x{did:x}.")
    target = matches[0]
elif arg == "off":
    if not native_1x:
        sys.exit("Could not find a 1x LoDPI mode on this display.")
    target = native_1x
else:
    want_map = {
        "1920": (1920, 1080, 2.0),
        "1600": (1600, 900,  2.0),
        "1440": (1440, 810,  2.0),
        "1280": (1280, 720,  2.0),
    }
    if arg not in want_map:
        sys.exit(f"Unknown mode '{arg}'. Use: list | 1920 | 1600 | 1440 | 1280 | id:<N> | off")
    tw, th, ts = want_map[arg]
    cand = [m for m in modes if m[1] == tw and m[2] == th and m[3] == ts]
    if not cand:
        sys.exit(
            f"Mode {tw}x{th} {ts:.0f}x not found on display 0x{did:x}!\n"
            "Make sure you ran enable-hidpi.sh, added nvfbhidpi=1 to boot-args, and rebooted."
        )
    cand.sort(key=lambda m: -m[4])
    target = cand[0]

old_id = cur.value
tid, tw, th, ts, thz = target[0], target[1], target[2], target[3], target[4]

print(f"Switching display 0x{did:x}: mode {old_id} -> mode {tid} ({tw}x{th} {ts:.0f}x @ {thz}Hz)...")
switch_mode(tid, permanent=(arg == "off"))

if arg == "off":
    print(f"Reverted permanently to {tw}x{th} 1x LoDPI @ {thz}Hz.")
    sys.exit(0)

print("\n>>> Check your screen now! Type 'y' + Enter within 15 seconds to SAVE permanently.")
print(">>> Do nothing (or press Enter) to auto-revert safely in 15 seconds...")
sys.stdout.flush()

with open("/dev/tty", "r") as tty:
    rlist, _, _ = select.select([tty], [], [], 15)
    if rlist:
        ans = tty.readline().strip().lower()
        if ans == "y":
            switch_mode(tid, permanent=True)
            print(f"SAVED permanently: {tw}x{th} {ts:.0f}x HiDPI Retina @ {thz}Hz!")
            sys.exit(0)

print(f"\nTimeout / cancelled — reverting safely back to mode {old_id}...")
switch_mode(old_id, permanent=False)
print("Reverted cleanly.")
