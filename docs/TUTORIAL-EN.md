# Complete macOS 15 Sequoia Installation Guide — AMD Ryzen 7040/8040 + NVIDIA RTX Laptop (HP Victus 15 & Similar)

> **Indonesian Version:** [TUTORIAL-ID.md](TUTORIAL-ID.md) | **Hardware Checklist:** [HARDWARE-CHECKLIST.md](HARDWARE-CHECKLIST.md) | **Troubleshooting:** [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | **AI Agent Prompts:** [../prompts/README.md](../prompts/README.md)

This guide walks step-by-step through installing **native macOS 15 Sequoia (Sealed System Volume `Yes`, zero OCLP root patches)** dual-booting alongside Windows 11 on modern **AMD Ryzen 7040/8040 (Zen 4) + NVIDIA GeForce RTX 20/30/40/50 Laptop** systems.

All commands and OpenCore configurations are cleanly separated for **MUX (dGPU-only)** vs **MUX-less (Optimus / Hybrid)** laptops, and avoid hardcoding monitor-specific refresh rates so the setup adapts safely to your exact display hardware.

---

## Table of Contents

1. [Disk & Storage Requirements](#1-disk--storage-requirements)
2. [Pre-Flight Hardware Audit & MUX vs MUX-less Detection](#2-pre-flight-hardware-audit--mux-vs-mux-less-detection)
3. [BIOS / UEFI Settings](#3-bios--uefi-settings)
4. [Preparing the macOS 15 Sequoia Installer & OpenCore EFI](#4-preparing-the-macos-15-sequoia-installer--opencore-efi)
5. [Initial macOS 15 Sequoia Installation](#5-initial-macos-15-sequoia-installation)
6. [Installing the NVIDIA RTX Driver (NullMoth v3.1) — MUX vs MUX-less](#6-installing-the-nvidia-rtx-driver-nullmoth-v31--mux-vs-mux-less)
7. [Native Sequoia Wi-Fi 6 & Bluetooth 5.x (Realtek RTL8852BE)](#7-native-sequoia-wi-fi-6--bluetooth-5x-realtek-rtl8852be)
8. [Audio (AppleALC), Brightness (MonitorControl) & System Optimizations](#8-audio-applealc-brightness-monitorcontrol--system-optimizations)
9. [Enabling True Retina 2x HiDPI (Optional, Recommended for 1080p)](#9-enabling-true-retina-2x-hidpi-optional-recommended-for-1080p)
10. [Internal NVMe Dual-Boot Migration Alongside Windows 11](#10-internal-nvme-dual-boot-migration-alongside-windows-11)
11. [Developer Tools (MacPorts) & Final Verification](#11-developer-tools-macports--final-verification)

---

## 1. Disk & Storage Requirements

Plan your storage before shrinking or formatting any drive:

| Drive / Partition | Minimum Size | Recommended | Purpose |
|---|---|---|---|
| **1. USB Installer / Rescue Stick** | **16 GB** | **32 GB** (USB 3.0+) | Hosts OpenCore EFI + macOS 15 Sequoia Recovery/Installer. **Keep this stick intact afterward as your emergency Rescue USB!** |
| **2. Optional Staging External SSD *(Highly Recommended)*** | **128 GB** | **256 GB** (USB-C / USB 3.2) | Safest workflow: install macOS, build GPU/Wi-Fi/BT drivers, and verify 100% stability externally before touching your internal Windows NVMe. |
| **3. Internal NVMe Free Partition *(Dual-Boot)*** | **100 GB** | **150 – 250 GB** | Dedicated APFS container for macOS 15 Sequoia alongside Windows 11. (Base OS + Xcode CLT + daily apps take ~45–60 GB.) |
| **4. Internal NVMe EFI System Partition (ESP)** | **200 MB** (`>= 60 MB` free) | **260 – 500 MB** | Hosts `EFI/OC` (~45–55 MB) beside untouched `EFI/Microsoft` (~30–40 MB). If Windows created a 100 MB ESP, create a separate 300 MB FAT32 EFI partition instead. |

> **Note:** You can install directly onto an internal NVMe partition using only **1× 16–32 GB USB stick** (without a staging SSD) — just be extra careful to back up your Windows `EFI` folder before making changes!

---

## 2. Pre-Flight Hardware Audit & MUX vs MUX-less Detection

Run the read-only Windows PowerShell audit in [HARDWARE-CHECKLIST.md](HARDWARE-CHECKLIST.md) first and note:
1. **Physical CPU core count** (e.g., Ryzen 5 8645HS = `6` cores; Ryzen 7 8845HS = `8` cores).
2. **Display wiring architecture:**
   - **MUX (Discrete / dGPU-only):** Internal laptop screen wired directly to the NVIDIA RTX GPU (or BIOS provides a *Discrete Only* toggle).
   - **MUX-less (Optimus / Hybrid):** Internal laptop screen wired to the AMD iGPU with no BIOS MUX switch (e.g., **HP Victus 15**).
3. **Windows BitLocker / Device Encryption:** MUST be **OFF / Decrypted (`0%`)** before shrinking `C:`.
4. **Exact PCI/USB IDs** for Wi-Fi, Bluetooth, and Audio Codec.

---

## 3. BIOS / UEFI Settings

Enter BIOS (HP: `F10`, Lenovo/ASUS/Acer: `F2`/`Del`) and configure:

- **Secure Boot:** `Disabled`
- **Fast Boot:** `Disabled`
- **SATA / NVMe Mode:** `AHCI` (never RAID / VMD)
- **TPM 2.0 / Pluton:** Leave `Enabled` (keeps Windows 11 happy)
- **SVM / AMD-V (Virtualization):** OK to leave `Enabled`
- **MUX Laptops ONLY:** Set **Graphics Switcher / GPU Mode** to **`Discrete Only`** (dGPU-only).
- **MUX-less Laptops:** No GPU switch exists in BIOS — proceed directly to Step 4.

---

## 4. Preparing the macOS 15 Sequoia Installer & OpenCore EFI

> **Why aren't `.kext`, `.efi`, or NullMoth binaries included in this repo?**
> For supply-chain safety and license compliance (NullMoth is *PolyForm Noncommercial*, Realtek `.bin` firmware is proprietary), download fresh official releases from the upstream links listed in [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md).

### 4.1 Create the macOS 15 Sequoia USB Installer (from Windows)

1. Download [OpenCorePkg Release](https://github.com/acidanthera/OpenCorePkg/releases) (`1.0.3` or newer) and extract it.
2. Fetch the official **macOS 15 Sequoia** recovery image via `Utilities/macrecovery/macrecovery.py`:
   ```powershell
   # Run in PowerShell inside OpenCorePkg\Utilities\macrecovery
   python3 .\macrecovery.py -b Mac-7BA5B2D9E42DDD94 -m 00000000000000000 download
   ```
   *(If you have access to another Mac, creating a full offline installer via `createinstallmedia` is even faster and requires no network during install.)*
3. Format your USB flash drive (≥ 16 GB) as **GPT + FAT32** (label `OPENCORE`), then copy:
   - The downloaded `com.apple.recovery.boot/` folder to the USB root.
   - `X64/EFI/` from OpenCorePkg to the USB root (`EFI/BOOT` and `EFI/OC`).

### 4.2 Populate `EFI/OC/` Drivers, ACPI & Kexts

Using [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md):

1. **`EFI/OC/ACPI/`:**
   - **HP Victus 15-fb2xxx (Ryzen 8645HS):** Copy all `.aml` files from [`efi-template/ACPI/`](../efi-template/ACPI/).
   - **Other laptop models:** Generate `SSDT-EC.aml`, `SSDT-PLUG-ALT.aml`, and `SSDT-RTCAWAC.aml` from your own Windows DSDT using [SSDTTime](https://github.com/corpnewt/SSDTTime), and add `SSDT-USBX.aml`, `SSDT-XOSI.aml`, and `SSDT-ALIBFix.aml`.
2. **`EFI/OC/Drivers/`:**
   - `OpenRuntime.efi`, `OpenCanopy.efi`, `ResetNvramEntry.efi`, `HfsPlus.efi`, and **`KernReserveLow.efi`** (essential to prevent AMD USB storage disconnects!).
3. **`EFI/OC/Kexts/`:**
   - Download all required kexts from [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md):
     - Core: `Lilu`, `AMFIPass`, `AppleALC`, `AppleMCEReporterDisabler`, `ECEnabler`, `NVMeFix`, `RestrictEvents`, `VirtualSMC`, `SMCBatteryManager`, `USBToolBox`, `UTBDefault` (or your custom `UTBMap.kext`), `VoodooI2C` + `VoodooI2CHID`, `VoodooPS2Controller`, `WhateverGreen`, `XhciNudge`.
     - Network/BT: `RealtekRTL8111`, **`AirportRTW` V2.3.3 Sequoia-native** (for RTL8852BE), `BlueToolFixup` (from BrcmPatchRAM).
     - Leave `PrimeBridge.kext` and `RTLBluetoothFirmware.kext` for Steps 6 & 7 — we build both locally inside macOS!

#### 4.2b USB Port Mapping in Windows (`USBToolBox` — Recommended for Non-Victus Laptops)
macOS enforces a strict 15-port limit per USB controller. While `UTBDefault.kext` is fine for initial booting, generating a custom `UTBMap.kext` in Windows guarantees your internal Bluetooth, webcam, and USB-A/USB-C ports work reliably:
1. Download **`Windows.exe`** from [USBToolBox Tool Releases](https://github.com/USBToolBox/tool/releases) and launch it in Windows.
2. Select **`D` (Discover Ports)** -> plug a USB 2.0 device and a USB 3.0 device into **every** USB-A and USB-C port (flip USB-C both orientations!).
3. Go back (`B`) -> select **`S` (Select Ports and Build Kext)** -> verify internal devices (Bluetooth & Webcam) are set to type **`255` (Internal)** and keep `<= 15` enabled ports per controller -> press **`K`** to build `UTBMap.kext`.
4. Place `UTBMap.kext` in `EFI/OC/Kexts/` replacing `UTBDefault.kext` (keep `USBToolBox.kext` loaded before it!).

### 4.3 Select & Customize `config.plist`

*(For a full breakdown of every `boot-args` flag, see Section 6 of [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md).)*

Copy the matching template to `EFI/OC/config.plist`:
- **MUX-less (Optimus) laptop:** start from [`efi-template/config-muxless.plist`](../efi-template/config-muxless.plist)
- **MUX (BIOS Discrete Only) laptop:** start from [`efi-template/config-mux-dgpu.plist`](../efi-template/config-mux-dgpu.plist)

Open `EFI/OC/config.plist` in [ProperTree](https://github.com/corpnewt/ProperTree) and apply **4 required customizations** before your first boot:

1. **Generate Unique SMBIOS (MANDATORY):**
   - Run [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) and generate **`MacBookPro16,2`**.
   - Replace the placeholder `SystemSerialNumber`, `MLB`, `SystemUUID`, and `ROM` under `PlatformInfo -> Generic`. **Never boot or sign into Apple services with placeholder values!**
2. **Match Your Physical CPU Core Count (AMD Vanilla Patches):**
   - Under `Kernel -> Patch`, locate the three `algrey - Force cpuid_cores_per_package` patches.
   - The template defaults to **`06`** (6 physical cores, e.g., Ryzen 5 8645HS / 7640HS).
   - For an **8-core** CPU (Ryzen 7 8845HS / 7840HS), change the 2nd byte of `Replace` from `06` -> **`08`** (4 cores = `04`, 12 cores = `0C`, 16 cores = `10`).
3. **Disable Not-Yet-Built Kexts for First Boot:**
   - Under `Kernel -> Add`, verify:
     - `PrimeBridge.kext` -> **`Enabled = False`**
     - `RTLBluetoothFirmware.kext` -> **`Enabled = False`** (enabled after building in Step 7)
     - `VoodooPS2Controller.kext/Contents/PlugIns/VoodooInput.kext` -> **`Enabled = False`** (prevents duplicate `VoodooInput` conflict with `VoodooI2C`)
4. **Temporary Installer-Phase Boot Settings (Step 5 only):**
   - Add `-v` to `NVRAM -> Add -> 7C436110... -> boot-args` so verbose boot logs are visible during initial setup.
   - **MUX-less laptops ONLY (during initial OS install BEFORE NullMoth is installed):**
     - Temporarily set `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`False`**
     - Temporarily remove `nvfbforce=1 nvcursor=0 -nvrmnoflip` from `boot-args` so macOS Recovery displays on your internal panel via the standard UEFI GOP framebuffer.
     - You will re-enable them in Step 6B right after installing NullMoth + PrimeBridge!

---

## 5. Initial macOS 15 Sequoia Installation

1. Plug in your OpenCore USB stick (and optional Staging External SSD).
2. Power on -> open the UEFI Boot Menu (**HP: `F9`**, Lenovo: `F12`, ASUS: `Esc`/`F8`) -> boot OpenCore.
3. Choose **macOS Installer / Recovery** from the OpenCore picker.
4. Open **Disk Utility** -> click *View -> Show All Devices*:
   - **Staging External SSD path:** Select your external SSD -> *Erase* -> Format: **APFS**, Scheme: **GUID Partition Map**, Name: `Macintosh HD`.
   - **Direct Internal NVMe path:** **DO NOT** erase the whole NVMe drive! Select ONLY the empty pre-shrunk partition (≥ 100 GB) -> *Erase* -> Format: **APFS**.
5. Close Disk Utility -> click **Install macOS Sequoia** -> choose your target APFS volume.
6. The laptop will reboot 2–3 times automatically (select `macOS Installer` in OpenCore until your macOS volume name appears).
7. Complete macOS Setup Assistant. Display acceleration is not active yet — that comes next!

> **SAFETY CHECKPOINT:** Zip a backup copy of this working `EFI` folder (`EFI-working-baseline.zip`) before editing anything further. Always change **one logical variable per reboot**!

---

## 6. Installing the NVIDIA RTX Driver (NullMoth v3.1) — MUX vs MUX-less

### 6.0 Common Step (Both MUX and MUX-less)

1. Download the official **NullMoth NVIDIA Driver v3.1** release tarball directly from its official source and extract it in macOS (e.g., `~/Downloads/nullmoth-nvidia-3.1/`).
2. Open Terminal and install the base NullMoth driver **WITHOUT** `--hybrid`:
   ```sh
   cd ~/Downloads/nullmoth-nvidia-3.1
   sudo ./nullmoth-setup.sh
   ```
   *(Wait until `/Library/Extensions/{NVRM,NVAccel,NVRMFB,NVRMAGDC}.kext` are installed and the Auxiliary Kernel Collection finishes rebuilding with `RESULT ok`.)*

Now follow **ONLY** the path matching your laptop's display wiring:

---

### Path A — MUX Laptop (BIOS Discrete / dGPU-only Mode)

If your internal laptop panel is wired directly to the NVIDIA RTX GPU:

1. **Do NOT** install `PrimeBridge` and **do NOT** run `--hybrid copy`!
2. Mount your EFI and ensure `EFI/OC/config.plist` matches [`efi-template/config-mux-dgpu.plist`](../efi-template/config-mux-dgpu.plist):
   - `Kernel -> Add -> PrimeBridge.kext` = **`False`**
   - `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`False`**
   - `Kernel -> Patch`: `algrey | _mtrr_update_action | fix PAT | 10.13+` and `Algrey / Zormeister | _mtrr_update_action | Fix PAT | 15.0+` = **`True`**
   - Clean `boot-args` (no PrimeBridge flags):
     ```text
     keepsyms=1 -vi2c-force-polling nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 npci=0x3000 nvfb=1 nvaccel=1 gfxrst=4 xhcinudge=1
     ```
3. Validate before rebooting:
   ```sh
   plutil -lint /Volumes/EFI/EFI/OC/config.plist
   ```
4. **Reboot!** Both your internal panel and external displays now run native **NVIDIA RTX Metal 3** with hardware cursor and zero-copy page flips at native refresh rates!
5. Verify in Terminal:
   ```sh
   system_profiler SPDisplaysDataType | grep -E "Chipset|VRAM|Metal|Resolution"
   sysctl debug.nvaccel_iop_flip debug.nvaccel_iop_flips
   ```

---

### Path B — MUX-less / Optimus Laptop (e.g., HP Victus 15)

> **CRITICAL WARNING:** On NullMoth v3.1, **NEVER** run `nullmoth-setup.sh --hybrid copy` (`NMGopFB` v2.9 has upstream panic bug `#555` on hybrid laptops). Use **`PrimeBridge`** instead.

#### Step 6B.1 — Install Xcode Command Line Tools
Required to compile `PrimeBridge.kext` and build the patched `NVRMFB.kext`:
```sh
xcode-select --install
# Verify once installation completes:
clang --version
```

#### Step 6B.2 — Clone `PrimeBridge v0.7.1` & Apply Patches
```sh
git clone --branch v0.7.1 --depth 1 https://github.com/myvoow/PrimeBridge.git ~/PrimeBridge
cd ~/PrimeBridge

# 1. REQUIRED on macOS: fixes BSD patch TTY hang inside build-nvrmfb.sh
patch -p1 --batch --fuzz=0 -i /path/to/repo/patches/primebridge-bsd-patch-fix.patch

# 2. OPTIONAL (Highly Recommended):
#    - Auto-detects external HDMI/DP monitors -> native zero-copy refresh rate (blanks internal panel, 0% CPU)
#    - Enables True Retina 2x HiDPI downscaler (nvfbhidpi=1) for internal panel
patch -p1 --batch --fuzz=0 -i /path/to/repo/patches/primebridge-auto-external-hidpi.patch
```

#### Step 6B.3 — Build `PrimeBridge.kext` and Patched `NVRMFB` / `NVAccel`
1. Compile `PrimeBridge.kext`:
   ```sh
   cd ~/PrimeBridge/PrimeBridge-source
   ./build.sh
   # Output: ~/PrimeBridge/PrimeBridge-source/dist/PrimeBridge.kext
   ```
2. Build & install the `nvfbforce`-patched `NVRMFB.kext` + `NVAccel.kext` against your downloaded NullMoth 3.1 tarball:
   ```sh
   cd ~/PrimeBridge
   # Replace path with your downloaded nullmoth-nvidia-3.1.tar.gz:
   sudo ./install-nvrmfb.sh ~/Downloads/nullmoth-nvidia-3.1.tar.gz
   ```
   *(This patches NVRMFB/NVAccel, runs `test_nvfbforce.py`, installs into `/Library/Extensions/`, and rebuilds the Auxiliary Kernel Collection.)*

#### Step 6B.4 — Configure `EFI/OC/config.plist` (MUX-less)
Mount your EFI partition and:
1. Copy `~/PrimeBridge/PrimeBridge-source/dist/PrimeBridge.kext` into `EFI/OC/Kexts/PrimeBridge.kext`.
2. Ensure your config matches [`efi-template/config-muxless.plist`](../efi-template/config-muxless.plist):
   - `Kernel -> Add -> PrimeBridge.kext` = **`True`** (last entry after `WhateverGreen` & `XhciNudge`)
   - `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`True`** *(prevents `IONDRVFramebuffer` from stealing index 0 from `NVRMFB`)*
   - `Kernel -> Patch`: **Disable (`Enabled = False`)** all `Fix PAT` (`_mtrr_update_action`) patches! *(Required so AMD PAT Write-Combining works — speeds up `PrimeBridge` framebuffer copies by ~10×!)*
   - `NVRAM -> Add -> 7C436110... -> boot-args`:
     ```text
     keepsyms=1 -vi2c-force-polling nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 npci=0x3000 nvfb=1 nvaccel=1 nvfbforce=1 nvcursor=0 -nvrmnoflip gfxrst=4 xhcinudge=1
     ```
3. Run `plutil -lint /Volumes/EFI/EFI/OC/config.plist` and **Reboot**!

#### Step 6B.5 — Verify & Optional Refresh Rate Tuning
Once logged into your internal laptop screen:
```sh
~/PrimeBridge/doctor.sh
system_profiler SPDisplaysDataType | grep -E "Chipset|VRAM|Metal|Resolution"
```
Expected result: `Metal Support: Metal 3` and `doctor.sh` reporting `all good` (`PA6 WC`).

- **Internal Panel Refresh Rate Tip:**
  - If `doctor.sh` measures a 120 Hz or 144 Hz panel, re-running `sudo ./install-nvrmfb.sh` lets `PrimeBridge` generate a half-rate forced EDID (e.g., `71.87 Hz` on a 144 Hz panel).
  - Add `primehz=<2x forced Hz>` to `boot-args` to eliminate frame drops (e.g., `primehz=120` for 60 Hz forced mode, or `primehz=144` for ~72 Hz forced mode).
- **External Monitor Tip (HDMI / USB-C DP):**
  - With `primebridge-auto-external-hidpi.patch` applied, connecting an external monitor automatically hands direct zero-copy hardware flips to your monitor at its **full native refresh rate** (60/75/120/144/165+ Hz depending on your monitor) while blanking the laptop panel (`0% CPU`)!

---

## 7. Native Sequoia Wi-Fi 6 & Bluetooth 5.x (Realtek RTL8852BE)

### 7.1 Native Sequoia Wi-Fi 6 (`AirportRTW V2.3.3` — Zero OCLP!)
- **Avoid this common trap:** Do **NOT** use older `AirportRTW v2.0.0` (Ventura legacy `IOSkywalkFamily` / `IO80211FamilyLegacy`) — Sequoia's `airportd` rejects its scan struct (`EINVAL 22`) and shows "No Networks".
- Download **Sequoia-native `AirportRTW V2.3.3+`** from [souissiak1-maker/AirportRTW](https://github.com/souissiak1-maker/AirportRTW/releases).
- Place `AirportRTW.kext` in `EFI/OC/Kexts/` and enable it right after `AMFIPass.kext`.
- Keep `IOSkywalkFamily` / `IO80211FamilyLegacy` completely removed/disabled.
- Reboot -> native Wi-Fi 6 (`802.11ax`) works out of the box with Sealed SSV intact!

### 7.2 Full Bluetooth 5.x (`BlueToolFixup` + Local `RTLBluetoothFirmware` Build)
With `BlueToolFixup.kext` alone, Realtek RTL8852BE (`0BDA:B85C`) stays on its bare factory ROM (`v34898 c11`) with its 2.4 GHz RF radio asleep. Building `RTLBluetoothFirmware.kext` uploads the official `linux-firmware` RAM patch at boot.

1. Verify your Bluetooth USB Vendor/Product ID in Terminal:
   ```sh
   ioreg -p IOUSB -l | grep -E "USB Product Name|idVendor|idProduct" -B1 -A2
   ```
   *(HP Victus 15 uses `0x0BDA:0xB85C` = decimal `3034` / `47196`. If your PID differs, update `<key>idProduct</key>` inside `patches/RTLBluetoothFirmware-RTL8852BE/Info.plist` first!)*
2. Build locally (`embed_firmware.py` automatically downloads official `rtl8852bu_fw.bin` from `git.kernel.org/linux-firmware`):
   ```sh
   cd /path/to/repo/patches/RTLBluetoothFirmware-RTL8852BE
   make clean
   make
   ```
3. Copy `RTLBluetoothFirmware.kext` into `EFI/OC/Kexts/` alongside `BlueToolFixup.kext` (from [BrcmPatchRAM](https://github.com/acidanthera/BrcmPatchRAM/releases)).
4. Ensure exact `Kernel -> Add` load order:
   1. `Lilu.kext`
   2. `BlueToolFixup.kext`
   3. `RTLBluetoothFirmware.kext`
5. Ensure both Bluetooth NVRAM keys are present in `config.plist` (already in our templates):
   - `bluetoothExternalDongleFailed` = `00`
   - `bluetoothInternalControllerInfo` = `0000000000000000000000000000`
6. Reboot and verify:
   ```sh
   ioreg -l | grep -E "RTL-Status"
   system_profiler SPBluetoothDataType | grep -E "State:|Firmware Version:"
   ```
   Expected result: `"RTL-Status" = "firmware uploaded"` and `Firmware Version` upgraded to `v61467 c17076` (or newer)!

---

## 8. Audio (AppleALC), Brightness (MonitorControl) & System Optimizations

### 8.1 Audio (`AppleALC`)
- Both config templates pre-configure **`layout-id = 11`** under `DeviceProperties -> Add -> PciRoot(0x0)/Pci(0x8,0x1)/Pci(0x0,0x6)` for **HP Victus 15 (Realtek ALC245)** — enabling both internal speakers (`Node 0x14` + EAPD) and the 3.5mm headset jack (`Node 0x21`).
- **Different laptop model?** Find your HDEF PCI path with [Hackintool](https://github.com/benbaker76/Hackintool) or `gfxutil`, then test layouts for your codec from the [AppleALC Wiki](https://github.com/acidanthera/AppleALC/wiki/Supported-codecs).

### 8.2 Brightness Control (`MonitorControl`)
On MUX-less laptops (`PrimeBridge`), hardware brightness keys typically don't dim the AMD iGPU backlight directly. Install [MonitorControl](https://github.com/MonitorControl/MonitorControl/releases) for smooth software dimming and brightness hotkeys!

### 8.3 Power Management (`pmset`) & Blocking macOS 26 Auto-Upgrades
Run our helper script to disable unstable AMD+RTX S0ix sleep AND **disable automatic macOS major OS upgrades** (preventing accidental auto-upgrade to macOS 26 Tahoe, which breaks NullMoth & Wi-Fi!):
```sh
sudo sh /path/to/repo/scripts/optimize-macos.sh
```

---

## 9. Enabling True Retina 2x HiDPI (Optional, Recommended for 1080p)

macOS Sequoia dropped subpixel font anti-aliasing on `1x` 1080p displays, making text appear thin or jagged. Unlock **True 2x Retina HiDPI** (`3840x2160` -> `1920x1080 @ 2x`, or `1600x900 @ 2x` / `1440x810 @ 2x`):

1. *(MUX-less only)* Make sure `PrimeBridge.kext` was compiled with `patches/primebridge-auto-external-hidpi.patch`.
2. Add **`nvfbhidpi=1`** to `boot-args` in `EFI/OC/config.plist`.
3. Run our auto-detecting Display Override script:
   ```sh
   sudo sh /path/to/repo/scripts/enable-hidpi.sh
   ```
4. **Reboot** macOS.
5. Switch live using `hidpi.sh` (includes a **15-second automatic safety revert** if anything looks wrong!):
   ```sh
   # List available 2x Retina modes:
   sh /path/to/repo/scripts/hidpi.sh list

   # Try 1920x1080 2x Retina (exact 4K->1080p 2x2 downscale):
   sh /path/to/repo/scripts/hidpi.sh 1920
   # Or 1600x900 / 1440x810 2x Retina (roomier UI on 15.6" screens):
   sh /path/to/repo/scripts/hidpi.sh 1600
   ```
   Type `y` + Enter within 15 seconds to persist. To revert anytime, run `sh scripts/hidpi.sh off` or `sudo sh scripts/disable-hidpi.sh --confirm`.

---

## 10. Internal NVMe Dual-Boot Migration Alongside Windows 11

*(Skip Steps 10.1–10.3 if you installed macOS directly on your internal NVMe in Step 5 — jump straight to Step 10.4 to install `EFI/OC` on the internal NVMe ESP!)*

> **GOLDEN SAFETY RULES:**
> - **Back up your entire Windows ESP** (`EFI/Microsoft`, etc.) before touching the internal NVMe!
> - Ensure **BitLocker is OFF** in Windows before shrinking `C:`.
> - **NEVER** delete or overwrite `EFI/Microsoft`!

### 10.1 Shrink Windows & Create the NVMe APFS Partition
1. In Windows: open **Disk Management** -> right-click `C:` -> **Shrink Volume** by at least `102400 MB` (100 GB; `150–250 GB` recommended). Leave it unallocated or as an empty placeholder partition.
2. Boot macOS (from your Staging External SSD) -> inspect exact disk identifiers:
   ```sh
   diskutil list
   ```
   *(Double-check the exact partition size and identifier — NEVER touch your Windows NTFS partition!)*
3. Format **ONLY** the empty target partition as APFS (replace `disk0sX` with your partition):
   ```sh
   sudo diskutil eraseVolume APFS "macOS NVMe" /dev/disk0sX
   ```

### 10.2 Live-Clone macOS to NVMe (`asr`)
`asr` preserves the Sealed System Volume (`Sealed: Yes`) bit-for-bit:
```sh
sudo asr restore --source / --target "/Volumes/macOS NVMe" --erase --noprompt
```
Update Preboot & bless the new NVMe volume:
```sh
diskutil apfs list  # Find the new NVMe APFS volume identifier (e.g., diskXs1)
sudo diskutil apfs updatePreboot /dev/diskXs1
sudo bless --mount "/Volumes/macOS NVMe" --setBoot
```

### 10.3 Verify NVMe Boot & Enable Clean Apple-Logo Boot
1. Reboot via your USB/Staging OpenCore -> select **`macOS NVMe`** -> verify `diskutil apfs list` shows `PCI-Express` NVMe and `Sealed: Yes`.
2. Remove `-v` and `debug=0x100` from `boot-args` and set `Misc -> Debug -> Target = 0` for a clean Apple-logo boot.

### 10.4 Copy `EFI/OC` to the Internal NVMe ESP (Dual-Boot)
1. Mount the internal NVMe ESP (typically `disk0s1` — verify with `diskutil list` and confirm `>= 60 MB` free space!):
   ```sh
   sudo diskutil mount /dev/disk0s1
   df -h /Volumes/EFI   # (check exact mount path printed by diskutil mount)
   ```
2. **Back up Windows ESP first:**
   ```sh
   zip -r ~/Windows-ESP-backup.zip /Volumes/EFI/EFI
   ```
3. Copy **ONLY** `EFI/OC` onto the NVMe ESP (leave `EFI/Microsoft` completely untouched):
   ```sh
   cp -R /Volumes/USB_EFI/EFI/OC /Volumes/EFI/EFI/OC
   ```
4. In the NVMe ESP's `EFI/OC/config.plist`, set:
   - `Misc -> Boot -> LauncherOption` = **`Full`**
   - `Misc -> Boot -> LauncherPath` = **`\EFI\OC\OpenCore.efi`**
   - `Misc -> Boot -> Timeout` = **`3`** (or `5`)
5. Validate with `plutil -lint` and unmount the NVMe ESP.

### 10.5 Register OpenCore in UEFI NVRAM (HP Victus / InsydeH2O BIOS)
Many consumer laptops (especially **HP Victus / Pavilion / Omen with InsydeH2O UEFI**) ignore `\EFI\OC\OpenCore.efi` unless registered in `{fwbootmgr}` NVRAM.
1. Unplug your USB/staging drives and boot into **Windows 11**.
2. Open **PowerShell as Administrator** and run our safe helper script:
   ```powershell
   Set-ExecutionPolicy Bypass -Scope Process -Force
   .\scripts\windows-register-opencore.ps1
   ```
   *(This safely clones `{bootmgr}` into a new `OpenCore` entry — Windows Boot Manager is never altered!)*
3. **Restart!** The OpenCore picker will now greet you natively at every boot to choose **macOS** or **Windows 11**!

---

## 11. Developer Tools (MacPorts) & Final Verification

### 11.1 Install MacPorts (x86_64 Sequoia Replacement for Homebrew)
Modern Homebrew releases no longer support `x86_64` macOS. Install official Apple-notarized **MacPorts** in one command:
```sh
sudo sh /path/to/repo/scripts/install-macports.sh
```
Open a new Terminal window and install packages normally:
```sh
sudo port install git wget htop jq fastfetch
```

### 11.2 Final System Health Check
Run our read-only diagnostic script to confirm everything is healthy:
```sh
sh /path/to/repo/scripts/check-system.sh
```

Congratulations! Your AMD Ryzen + NVIDIA RTX laptop is now running **native macOS 15 Sequoia** side-by-side with Windows 11. If you hit any snags along the way, check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)!
