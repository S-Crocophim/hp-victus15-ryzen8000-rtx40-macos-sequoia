# OpenCore Kexts, Drivers & ACPI Manifest

This repository **does not redistribute third-party compiled binaries** (`.kext`, `.efi`, NullMoth drivers, or proprietary firmware blobs). Download fresh, official releases directly from the upstream repositories listed below to guarantee supply-chain integrity and respect upstream licenses.

> **Reference Tested OS:** macOS 15.8.3 Sequoia (`24H241`, Sealed SSV intact, zero OCLP root patches)
> **Reference Bootloader:** [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg/releases) (1.0.3+) + [AMD Vanilla Kernel Patches](https://github.com/AMD-OSX/AMD_Vanilla)

---

## 1. Core & Hardware Kexts (`EFI/OC/Kexts/`)

Load order in `config.plist` -> `Kernel` -> `Add` matters (especially `Lilu` first, `BlueToolFixup` before `RTLBluetoothFirmware`, and `VoodooI2C` plugins before `VoodooI2C`).

| # | Kext | Tested Version | Purpose | MUX-less (Optimus) | MUX (dGPU-only) | Official Source |
|---|---|---|---|---|---|---|
| 1 | `Lilu.kext` | `1.7.3` | Core kext patcher (must load first) | Required | Required | [acidanthera/Lilu](https://github.com/acidanthera/Lilu/releases) |
| 2 | `BlueToolFixup.kext` | `2.7.2` | macOS Sequoia Bluetooth stack fixup | Required (if BT) | Required (if BT) | [acidanthera/BrcmPatchRAM](https://github.com/acidanthera/BrcmPatchRAM/releases) |
| 3 | `RTLBluetoothFirmware.kext` | `1.2.0` | Uploads `RTBTCore` v2 firmware to Realtek RTL8852BE (`0BDA:B85C`) | Build locally (if RTL8852BE) | Build locally (if RTL8852BE) | [patches/RTLBluetoothFirmware-RTL8852BE](../patches/RTLBluetoothFirmware-RTL8852BE/) |
| 4 | `AMFIPass.kext` | `1.4.1` | Allows unsigned/non-Apple kexts cleanly without breaking SSV | Required | Required | [dhinakg/AMFIPass](https://github.com/dhinakg/AMFIPass/releases) |
| 5 | `AirportRTW.kext` | `2.3.3` (**Sequoia Native**) | Native macOS 15 Sequoia Wi-Fi 6 (`802.11ax`) for Realtek RTL8852BE — **NO OCLP needed!** | Required (if RTL8852BE) | Required (if RTL8852BE) | [souissiak1-maker/AirportRTW](https://github.com/souissiak1-maker/AirportRTW/releases) |
| 6 | `AppleALC.kext` | `1.9.9` | Native HD Audio (`layout-id = 11` for HP Victus ALC245) | Required | Required | [acidanthera/AppleALC](https://github.com/acidanthera/AppleALC/releases) |
| 7 | `AppleMCEReporterDisabler.kext` | `1.2` | Prevents AMD MCE kernel panic on macOS | Required (AMD) | Required (AMD) | [acidanthera/bugtracker / Dortania](https://github.com/acidanthera/bugtracker/files/3703498/AppleMCEReporterDisabler.kext.zip) |
| 8 | `BrightnessKeys.kext` | `1.0.4` | Routes Fn brightness keys cleanly | Optional | Optional | [acidanthera/BrightnessKeys](https://github.com/acidanthera/BrightnessKeys/releases) |
| 9 | `ECEnabler.kext` | `1.0.6` | Allows >8-bit Embedded Controller reads for battery percentage | Required (Laptop) | Required (Laptop) | [1Revenger1/ECEnabler](https://github.com/1Revenger1/ECEnabler/releases) |
| 10 | `NVMeFix.kext` | `1.1.4` | NVMe power management & compatibility | Recommended | Recommended | [acidanthera/NVMeFix](https://github.com/acidanthera/NVMeFix/releases) |
| 11 | `RealtekRTL8111.kext` | `2.4.2` | 1 Gbps Realtek PCIe Ethernet | Required (if RTL8111) | Required (if RTL8111) | [Mieze/RTL8111_driver_for_OS_X](https://github.com/Mieze/RTL8111_driver_for_OS_X/releases) |
| 12 | `RestrictEvents.kext` | `1.1.7` | CPU naming & SMBIOS memory/update event handling | Required | Required | [acidanthera/RestrictEvents](https://github.com/acidanthera/RestrictEvents/releases) |
| 13 | `VirtualSMC.kext` | `1.3.9` | Apple SMC emulation | Required | Required | [acidanthera/VirtualSMC](https://github.com/acidanthera/VirtualSMC/releases) |
| 14 | `SMCBatteryManager.kext` | `1.3.9` | Laptop battery percentage & charging status | Required (Laptop) | Required (Laptop) | [acidanthera/VirtualSMC](https://github.com/acidanthera/VirtualSMC/releases) |
| 15 | `SMCLightSensor.kext` | `1.3.9` | Ambient light sensor support (optional) | Optional | Optional | [acidanthera/VirtualSMC](https://github.com/acidanthera/VirtualSMC/releases) |
| 16 | `USBToolBox.kext` + `UTBDefault.kext` | `1.2.0` / `1.0` | USB port mapping (replace `UTBDefault` with your custom `UTBMap.kext` generated on Windows!) | Required | Required | [USBToolBox/kext](https://github.com/USBToolBox/kext/releases) |
| 17 | `VoodooI2C.kext` + `VoodooI2CHID.kext` | `2.9.1` | I2C Precision Touchpad (`-vi2c-force-polling`) | Required (I2C pad) | Required (I2C pad) | [VoodooI2C/VoodooI2C](https://github.com/VoodooI2C/VoodooI2C/releases) |
| 18 | `VoodooPS2Controller.kext` | `2.3.8` | Laptop PS/2 keyboard (**disable its nested `VoodooInput.kext`** to avoid conflict with `VoodooI2C/VoodooInput.kext`!) | Required (Laptop) | Required (Laptop) | [acidanthera/VoodooPS2](https://github.com/acidanthera/VoodooPS2/releases) |
| 19 | `WhateverGreen.kext` | `1.7.2` | Generic graphics quirks helper | Recommended | Recommended | [acidanthera/WhateverGreen](https://github.com/acidanthera/WhateverGreen/releases) |
| 20 | `XhciNudge.kext` | `1.0.0` | AMD single-MSI xHCI USB interrupter fix (`xhcinudge=1`) — prevents USB freezes/disconnects on Ryzen 7040/8040! | Required (Ryzen 7000/8000) | Required (Ryzen 7000/8000) | [MonkaKokosowa/XhciNudge](https://github.com/MonkaKokosowa/XhciNudge/releases) |
| 21 | `PrimeBridge.kext` | `0.7.1` (+ optional patch) | Copies RTX Metal 3 framebuffer to internal eDP GOP framebuffer on MUX-less laptops | **REQUIRED (MUX-less)** | **DISABLED (Do NOT enable!)** | [myvoow/PrimeBridge](https://github.com/myvoow/PrimeBridge) |

> **IMPORTANT Wi-Fi Note (Sequoia):** Always download the **Sequoia-native** release of `AirportRTW` (`V2.3.3` or newer). Older `v2.0.0` Ventura builds require `IOSkywalkFamily`/`IO80211FamilyLegacy` and fail to show Wi-Fi networks in Sequoia due to an `APPLE80211_IOC_SCAN_RESULT` struct-length mismatch (`EINVAL 22`).

---

## 2. GPU Driver (Installed in `/Library/Extensions/` — NOT in `EFI/OC/Kexts/`)

| Package | Tested Version | License | Where to Get |
|---|---|---|---|
| **NullMoth NVIDIA Driver** (`NVRM`, `NVAccel`, `NVRMFB`, `NVRMAGDC`) | `3.1` | PolyForm Noncommercial 1.0.0 (**NOT redistributed here!**) | Download directly from official NullMoth releases / documentation |

- **MUX (dGPU-only) laptops:** Install stock NullMoth `3.1` normally (`sudo ./nullmoth-setup.sh`). **Do NOT** run `--hybrid copy` and **do NOT** install `PrimeBridge`.
- **MUX-less (Optimus) laptops:** Install stock NullMoth `3.1` first, then run `PrimeBridge`'s `install-nvrmfb.sh` to build & install the `nvfbforce`-patched `NVRMFB.kext` + `NVAccel.kext` into `/Library/Extensions/` and rebuild the Auxiliary Kernel Collection (`kmutil`). **Do NOT** use NullMoth 3.1's built-in `--hybrid copy` (`NMGopFB`) due to upstream boot panic `#555`.

---

## 3. UEFI Drivers (`EFI/OC/Drivers/`)

| Driver | Purpose | Official Source |
|---|---|---|
| `OpenRuntime.efi` | Core OpenCore runtime services | [acidanthera/OpenCorePkg](https://github.com/acidanthera/OpenCorePkg/releases) |
| `OpenCanopy.efi` | Graphical OpenCore boot picker UI | [acidanthera/OpenCorePkg](https://github.com/acidanthera/OpenCorePkg/releases) |
| `ResetNvramEntry.efi` | Adds "Reset NVRAM" entry in picker | [acidanthera/OpenCorePkg](https://github.com/acidanthera/OpenCorePkg/releases) |
| `HfsPlus.efi` | Reads HFS+ macOS installer volumes | [acidanthera/OcBinaryData](https://github.com/acidanthera/OcBinaryData/tree/master/Drivers) |
| `KernReserveLow.efi` | Reserves low memory to prevent AMD USB storage disconnects during macOS install/boot | [MonkaKokosowa/KernReserveLow](https://github.com/MonkaKokosowa/KernReserveLow/releases) |

---

## 4. ACPI SSDTs (`efi-template/ACPI/`)

The `.aml` files included in `efi-template/ACPI/` were generated and verified on **HP Victus 15-fb2xxx (AMD Ryzen 5 8645HS)**:

| SSDT | Enabled | Purpose | Safe for Other Laptops? |
|---|---|---|---|
| `SSDT-EC.aml` | Yes | Fake Embedded Controller for macOS power management | Regenerate via [SSDTTime](https://github.com/corpnewt/SSDTTime) on Windows for non-Victus laptops |
| `SSDT-PLUG-ALT.aml` | Yes | Modern CPU topology attachment for AMD/macOS | Regenerate via SSDTTime for different CPU core counts/DSDTs |
| `SSDT-RTCAWAC.aml` | Yes | Disables AWAC system clock & enables legacy RTC | Regenerate via SSDTTime for non-Victus laptops |
| `SSDT-USBX.aml` | Yes | Injects macOS USB power delivery properties | Generic — works on most laptops |
| `SSDT-XOSI.aml` | Yes | Spoofs Windows OSI (`_OSI` -> `XOSI`) for I2C touchpad & ACPI power | Generic — pairs with `_OSI to XOSI` ACPI patch |
| `SSDT-ALIBFix.aml` | Yes | Prevents AMD firmware `ALIB` hang on macOS | Pairs with `ALIB to XLIB` ACPI patch (Ryzen mobile) |
| `SSDT-USB-Reset.aml` | **No** (Disabled) | Optional USB hub reset (only enable temporarily while mapping ports) | Optional |

---

## 5. AMD Vanilla Kernel Patches — CPU Core Count Adjustment!

Both `config-muxless.plist` and `config-mux-dgpu.plist` include the **AMD Vanilla** `algrey - Force cpuid_cores_per_package` patches pre-configured for a **6-core CPU** (`06`, e.g., Ryzen 5 8645HS / 7640HS).

If your Ryzen CPU has a **different physical core count**, update the 2nd byte of `Replace` in all three `Force cpuid_cores_per_package` patches inside `Kernel` -> `Patch`:

| Physical Cores | Example CPUs | Hex Byte (`Replace` 2nd byte) |
|---|---|---|
| 4 cores | Ryzen 3 7440U | `04` |
| **6 cores (default in template)** | **Ryzen 5 8645HS / 7640HS / 8640U** | **`06`** |
| 8 cores | Ryzen 7 8845HS / 7840HS / 7745HX | `08` |
| 12 cores | Ryzen 9 7845HX | `0C` |
| 16 cores | Ryzen 9 7945HX | `10` |

---

## 6. OpenCore `boot-args` Reference Table

Understanding what each flag in `NVRAM -> Add -> 7C436110-AB2A-4BBB-A880-FE41995C9F82 -> boot-args` does:

| Flag | MUX-less | MUX (dGPU) | Purpose |
|---|---|---|---|
| `keepsyms=1` | Yes | Yes | Prints human-readable kernel symbols if a kernel panic ever occurs |
| `-vi2c-force-polling` | Yes | Yes | Runs `VoodooI2C` touchpad in reliable polling mode (prevents IRQ hangs on AMD Ryzen laptops) |
| `npci=0x3000` | Yes | Yes | Prevents PCI resource allocation freezes on AMD motherboards |
| `amfi_get_out_of_my_way=0x1` & `amfi=0x80` | Yes | Yes | Required alongside `AMFIPass.kext` so unsigned NullMoth / custom kexts load with Sealed SSV intact |
| `ipc_control_port_options=0` | Yes | Yes | Prevents Chromium/Electron/macOS sandbox IPC crashes with AMFI relaxed |
| `nvfb=1` & `nvaccel=1` | Yes | Yes | Enables NullMoth NVIDIA framebuffer (`NVRMFB`) and Metal 3 GPU acceleration (`NVAccel`) |
| `nvfbheads=4` | Yes | Yes | Exposes up to 4 display heads for internal + external HDMI/DP outputs |
| `-nvkmsnosmooth` | Yes | Yes | Prevents display modeset stutter during NullMoth KMS transitions |
| `gfxrst=4` | Yes | Yes | Clean GPU framebuffer reset handoff during boot |
| `xhcinudge=1` | Yes | Yes | Enables 1 ms interrupter polling in `XhciNudge.kext` (fixes AMD Ryzen 7000/8000 USB disconnects/stalls) |
| `nvfbforce=1` | **Required** | **Omit** | Forces `NVRMFB` to publish a virtual head when no physical dGPU internal eDP is wired (MUX-less only) |
| `nvcursor=0` | **Required** | **Omit** | Uses software cursor composited into framebuffer so cursor appears through `PrimeBridge` copies |
| `-nvrmnoflip` | **Required** | **Omit** | Keeps single staging framebuffer for `PrimeBridge` capture (our optional patch re-enables zero-copy flips automatically when an external monitor is plugged in!) |
| `primehz=<N>` | Optional | Omit | Sets `PrimeBridge` target capture rate to `2×` your forced EDID refresh rate (e.g., `primehz=120` for 60 Hz forced mode, `primehz=144` for 72 Hz forced mode) |
| `nvfbhidpi=1` | Optional | Optional | Unlocks 2x Retina HiDPI backing resolutions in `NVRMFB` (pairs with `scripts/enable-hidpi.sh` + `scripts/hidpi.sh`) |
| `nvrmtgp=1` | Optional | Optional | Opt-in NullMoth 3.1 TGP power-budget manager while on AC mains power (respects battery limits when unplugged) |
| `-v` | Installer only | Installer only | Verbose text boot log during initial setup; remove once stable for a clean Apple-logo boot |

