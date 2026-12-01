# Custom Patches (`PrimeBridge` & `RTLBluetoothFirmware`)

This directory contains **open-source patches and build sources only** — no proprietary binaries or license-restricted third-party packages are redistributed here.

---

## 1. `PrimeBridge` Patches (MUX-less / Optimus Laptops ONLY)

> **MUX Laptops (BIOS Discrete / dGPU-only mode):** Skip all `PrimeBridge` patches completely. Your internal panel is already wired directly to the NVIDIA dGPU.

Upstream project: [myvoow/PrimeBridge](https://github.com/myvoow/PrimeBridge) (v0.7.1, MIT License).

### Patch A — `primebridge-bsd-patch-fix.patch` (Required on macOS)
- **What it fixes:** macOS's BSD `patch` utility can hang indefinitely waiting for `/dev/tty` input during `NVRMFB-patch/build-nvrmfb.sh` when applying NullMoth patches non-interactively.
- **Change:** Adds `--batch` to the `patch` invocation inside `NVRMFB-patch/build-nvrmfb.sh`.

### Patch B — `primebridge-auto-external-hidpi.patch` (Recommended Optional Upgrade)
Adds two major quality-of-life improvements to `PrimeBridge 0.7.1`:
1. **Automatic External Monitor Passthrough (Zero-Copy Native Refresh Rate):**
   - Stock `PrimeBridge` forces `mirrorExternal_ = 1` when an external HDMI/DP monitor is connected, mirroring to the internal laptop screen over CPU staging copies and capping external monitors to ~60 Hz.
   - With this patch, when `NVRMFB` reports a real physical external display (`nvfbforce-display == 0`), `PrimeBridge` clears the internal laptop GOP panel black, skips framebuffer redirection, enables `debug.nvaccel_iop_flip = 1` for **100% zero-copy hardware page flips at your monitor's full native refresh rate**, and stops its capture timer (`0% CPU`).
   - When the external monitor is unplugged (`nvfbforce-display != 0`), it automatically runs full Metal 3 internal laptop display capture as normal. (You can still opt back into mirroring anytime by adding `primemirror=1` to `boot-args`.)
2. **True Retina 2x HiDPI Downscaler (`nvfbhidpi=1`):**
   - Allows `NVRMFB` to render at 2x Retina backing resolution (e.g., `3840x2160` -> `1920x1080 @ 2x`, or `3200x1800` -> `1600x900 @ 2x`, or `2880x1620` -> `1440x810 @ 2x`) and downscale crisply (`box-2x2` / bilinear LUT) into your native 1080p internal panel!

### How to Apply & Build `PrimeBridge`

```sh
# 1. Clone official PrimeBridge v0.7.1
git clone --branch v0.7.1 --depth 1 https://github.com/myvoow/PrimeBridge.git ~/PrimeBridge
cd ~/PrimeBridge

# 2. Apply BSD patch fix (always recommended on macOS)
patch -p1 --batch --fuzz=0 -i /path/to/repo/patches/primebridge-bsd-patch-fix.patch

# 3. Apply Auto-External + HiDPI Downscaler patch (optional, recommended)
patch -p1 --batch --fuzz=0 -i /path/to/repo/patches/primebridge-auto-external-hidpi.patch

# 4. Build PrimeBridge.kext
cd PrimeBridge-source
./build.sh
# Output: PrimeBridge-source/dist/PrimeBridge.kext
```

Then follow the **MUX-less** section in [docs/TUTORIAL-EN.md](../docs/TUTORIAL-EN.md) or [docs/TUTORIAL-ID.md](../docs/TUTORIAL-ID.md) to build the patched `NVRMFB.kext` + `NVAccel.kext` against your locally downloaded NullMoth tarball and copy `PrimeBridge.kext` to `EFI/OC/Kexts/`.

---

## 2. `RTLBluetoothFirmware-RTL8852BE/` (Realtek RTL8852BE Bluetooth)

See [RTLBluetoothFirmware-RTL8852BE/README.md](RTLBluetoothFirmware-RTL8852BE/README.md) for full build & USB ID customization instructions.
