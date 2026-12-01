# Battle-Tested Troubleshooting Guide

Every issue listed below was actually encountered, diagnosed at the kernel/binary level, and permanently solved during the real build of this project.

---

## 1. `PrimeBridge` `NVRMFB-patch/build-nvrmfb.sh` Hangs Silently

- **Symptom:** Running `./install-nvrmfb.sh` or `./build-nvrmfb.sh` freezes indefinitely with zero CPU usage and no output.
- **Root Cause:** macOS ships BSD `patch`, which attempts to prompt `/dev/tty` interactively when a hunk fails or reverses inside a non-interactive loop unless `--batch` is passed.
- **Fix:** Apply our included patch before running `install-nvrmfb.sh`:
  ```sh
  cd ~/PrimeBridge
  patch -p1 --batch --fuzz=0 -i /path/to/repo/patches/primebridge-bsd-patch-fix.patch
  ```

---

## 2. Boot Hang / Kernel Panic After Running `nullmoth-setup.sh --hybrid copy`

- **Symptom:** On MUX-less Ryzen laptops, running NullMoth 3.1's built-in `--hybrid copy` (`NMGopFB` + `nmhybrid=1`) hangs before `logd` or panics in `IOFramebuffer::powerStateWillChangeTo`.
- **Root Cause:** Known upstream NullMoth bug (`#555`) with `NMGopFB v2.9` on hybrid laptops.
- **Fix:**
  1. Never use `--hybrid copy` on MUX-less laptops with NullMoth 3.1.
  2. If you already ran it and can't boot, mount your EFI (via Windows or Rescue USB), temporarily add `-nvoff -nmgopfboff` to `boot-args`, boot macOS, and run:
     ```sh
     sudo ./nullmoth-setup.sh --hybrid off
     ```
  3. Remove `-nvoff -nmgopfboff`, then use **`PrimeBridge`** instead!

---

## 3. External Monitor Capped at 60 Hz & Laptop Screen Stays Mirrored (MUX-less)

- **Symptom:** Plugging in a high-refresh HDMI/DP monitor (120/144/165/180/200+ Hz) caps output to 60 Hz, mirrors onto the internal laptop screen, and `sysctl debug.nvaccel_iop_flips` stays `0`.
- **Root Cause:** Stock `PrimeBridge 0.7.1` sets `mirrorExternal_ = 1` when an external monitor attaches, copying frames over CPU staging buffers and keeping `-nvrmnoflip` active.
- **Fix:** Apply [`patches/primebridge-auto-external-hidpi.patch`](../patches/primebridge-auto-external-hidpi.patch) and rebuild `PrimeBridge.kext`. When a real external display is plugged in (`nvfbforce-display == 0`), `PrimeBridge` blanks the internal panel black, enables `debug.nvaccel_iop_flip = 1` for **100% zero-copy hardware flips at your monitor's native refresh rate**, and stops its capture timer (`0% CPU`).

---

## 4. Internal Laptop Screen Feels Slightly Choppy (~60 FPS on a 72 Hz / 144 Hz Panel)

- **Symptom:** `PrimeBridge` builds a `71.87 Hz` (half of 144 Hz) forced EDID, yet animations feel capped near 60 FPS with periodic micro-stutters.
- **Root Cause:** Stock `PrimeBridge` defaults to `TargetHz = 60`, dropping ~12 frames per second out of a 72 Hz display cycle.
- **Fix:** Add `primehz=<2x forced Hz>` to your OpenCore `boot-args`:
  - If your forced EDID runs at ~`72 Hz` (144 Hz panel) -> add `primehz=144`
  - If your forced EDID runs at `60 Hz` (60/120 Hz panel) -> add `primehz=120`

---

## 5. `AirportRTW` Wi-Fi Loads Without Panic, Scans Networks in Hardware, but macOS Shows "No Networks"

- **Symptom:** Using older `AirportRTW v2.0.0` (with `IOSkywalkFamily` + `IO80211FamilyLegacy`), `ioreg` shows networks detected (`RTW89Net80211NodeCount > 0`), yet macOS Sequoia Wi-Fi menu is completely empty.
- **Root Cause:** Legacy Ventura `IO80211FamilyLegacy` expects a `1164`-byte (`0x48c`) scan result struct, whereas macOS 15 Sequoia's `airportd` sends a `2264`-byte `APPLE80211_IOC_SCAN_RESULT` ioctl, returning `EINVAL (22)`.
- **Fix:**
  1. Download **Sequoia-native `AirportRTW V2.3.3+`** (`AirportRTW-Sequoia-Release.zip`) from [souissiak1-maker/AirportRTW](https://github.com/souissiak1-maker/AirportRTW/releases).
  2. **Remove / disable** `IOSkywalkFamily.kext`, `IO80211FamilyLegacy.kext`, `AirPortBrcmNIC.kext`, the `Allow IOSkywalk Downgrade` Kernel Block, and old `AirportRTW89` kernel patches.
  3. Zero OCLP root patches needed — your Sealed System Volume stays 100% intact!

---

## 6. Realtek RTL8852BE Bluetooth Shows "On", but Never Finds Any Devices

- **Symptom:** With `BlueToolFixup.kext` alone, Bluetooth toggles On in System Settings, but scanning spins forever and finds nothing (`0 Advertising Events`). `system_profiler SPBluetoothDataType` shows `Firmware Version: v34898 c11` (bare factory ROM `0x8852 / 0x000B`).
- **Root Cause:** Realtek RTL8852BE ships with a bare boot ROM that keeps its 2.4 GHz RF transceiver asleep until RAM patch firmware (`rtl8852bu_fw.bin`, `RTBTCore` v2 format) is uploaded over USB HCI `0xFC20`.
- **Fix:** Build and install our included [`patches/RTLBluetoothFirmware-RTL8852BE`](../patches/RTLBluetoothFirmware-RTL8852BE/) kext (loaded right after `BlueToolFixup.kext`). Verify `ioreg -l | grep RTL-Status` prints `"firmware uploaded"` and `Firmware Version` jumps to `v61467 c17076` (or newer).

---

## 7. Realtek ALC245 Headset Works, but Internal Laptop Speakers Are Silent

- **Symptom:** Using common `layout-id` values like `12` or `13` gives working 3.5mm headphone audio, while internal HP Victus speakers remain completely silent.
- **Root Cause:** On HP Victus 15 (ALC245), the internal speaker amplifier is wired to HDA `Node 0x14` requiring EAPD (`0x70c=02`), whereas layouts `12` and `13` route speakers to `Node 0x17`.
- **Fix:** Set `DeviceProperties -> Add -> <Your HDEF PCI Path> -> layout-id` to **`11`** (`<0B000000>` in Data, or `11` Number). If you have a different laptop/codec, test each layout listed on the [AppleALC wiki](https://github.com/acidanthera/AppleALC/wiki/Supported-codecs) one at a time.

---

## 8. HP Victus / InsydeH2O BIOS Hides OpenCore After NVMe Dual-Boot Migration

- **Symptom:** You copied `EFI/OC` onto the internal NVMe EFI System Partition alongside Windows 11, unplugged your USB stick, and the laptop boots straight into Windows — OpenCore doesn't even appear in the `F9` Boot Device menu!
- **Root Cause:** Consumer InsydeH2O UEFI firmware only displays NVRAM-registered `{fwbootmgr}` entries and ignores unregistered `.efi` files on internal NVMe drives.
- **Fix:** Boot Windows, open **PowerShell as Administrator**, and run [`scripts/windows-register-opencore.ps1`](../scripts/windows-register-opencore.ps1). It safely clones `{bootmgr}` into a separate `OpenCore` NVRAM entry pointing to `\EFI\OC\OpenCore.efi` without touching Windows Boot Manager.

---

## 9. Blurry / Jagged Text on 1080p Internal Screen in macOS Sequoia

- **Symptom:** Fonts look thin, jagged, or blurry at native `1920x1080` (`1x` LoDPI).
- **Root Cause:** Apple removed subpixel anti-aliasing from macOS years ago and assumes Retina `2x` HiDPI displays.
- **Fix:**
  1. Build `PrimeBridge` with `patches/primebridge-auto-external-hidpi.patch` (MUX-less) or use native HiDPI (MUX).
  2. Add `nvfbhidpi=1` to `boot-args`.
  3. Run `sudo sh scripts/enable-hidpi.sh`, reboot, then run `sh scripts/hidpi.sh 1920` (or `1600` / `1440`) and confirm within 15 seconds.

---

## 10. Homebrew Refuses to Install on x86_64 macOS Sequoia

- **Symptom:** Official Homebrew `install.sh` aborts stating Intel/x86_64 macOS is unsupported.
- **Root Cause:** Upstream Homebrew deprecated/dropped x86_64 macOS support in newer releases.
- **Fix:** Run `sudo sh scripts/install-macports.sh` to install official Apple-notarized **MacPorts** for macOS 15 Sequoia (`sudo port install git wget htop jq fastfetch ...`).

---

## 11. macOS Tries to Auto-Update to macOS 26 Tahoe (DO NOT UPGRADE!)

- **Symptom:** System Settings offers an upgrade to macOS 26 Tahoe (or tries to download it in the background).
- **Root Cause:** Upgrading to macOS 26 breaks unsigned/x86_64 GPU & Wi-Fi kexts (NullMoth, AirportRTW, etc.) and drops Intel/x86_64 compatibility on newer builds.
- **Fix:** Run `sudo sh scripts/optimize-macos.sh` to disable automatic macOS downloads and major upgrades, and always stay on **macOS 15.x Sequoia** until upstream OpenCore + NullMoth explicitly support newer releases!

---

## 12. Performance Feels Choppy / Battery Drains Quickly When Unplugged (Battery Mode)

- **Symptom:** When running on battery (AC adapter unplugged), UI scrolling feels slightly stuttery (especially with 4K 2x Retina HiDPI active) and battery runtime is shorter (~40–50 W draw on MUX-less RTX laptops).
- **Root Cause (Hardware VBIOS Limit, NOT macOS CPU Throttling):**
  - Even though your Ryzen CPU still runs full clocks (~4.2–4.4 GHz), gaming laptops enforce a **hardware VBIOS / Embedded Controller battery power cap** on the NVIDIA RTX GPU the instant the AC adapter is disconnected (protecting the ~52–70 Wh battery from over-current shutdown).
  - On MUX-less laptops running `PrimeBridge`, the RTX dGPU stays awake continuously to drive the display — combining 4K `3840x2160` HiDPI rendering with battery-capped GPU clocks causes occasional `25–45 ms` frame spikes.
- **Workaround / Fix:**
  1. When unplugging for mobile battery use, temporarily disable 2x Retina HiDPI to cut GPU pixel load by 4× (immediately smoother UI + lower power draw):
     ```sh
     sh scripts/hidpi.sh off
     ```
  2. Re-enable 2x Retina HiDPI in 1 second when plugged back into AC power:
     ```sh
     sh scripts/hidpi.sh 1920
     ```
  3. *(Optional AC-only boost)* NullMoth 3.1 supports `nvrmtgp=1` in `boot-args` to raise the GPU TGP budget **while on mains/AC power** (it intentionally respects battery safety limits when unplugged).

---

## 13. Laptop Fans Seem Silent / Off in macOS (HP Victus / Gaming Laptops)

- **Symptom:** Fans sound completely off or barely audible during light macOS usage (especially on battery).
- **Root Cause:** macOS has no native fan-curve driver for HP OMEN/Victus Embedded Controllers (EC). Instead, **your laptop's hardware EC firmware autonomously controls fan speeds** based on real CPU/GPU die temperatures — independent of the OS. When BIOS **`Fan Always On`** is `Disabled`, the EC holds fans at `0 RPM` (passive silent mode) below ~55 °C.
- **Verification & Fix:**
  - Under sustained AC load (e.g., compiling or heavy GPU usage for 2–3 minutes), verify warm air exhausts from the rear vents automatically — if fans ramp up on their own, your hardware EC thermal safety is working 100% normally.
  - If you prefer continuous active airflow in macOS (never `0 RPM`), enter **BIOS (`F10` on HP) -> Configuration -> `Fan Always On` -> `Enabled`**.

