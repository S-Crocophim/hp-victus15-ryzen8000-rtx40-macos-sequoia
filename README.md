# macOS 15 Sequoia on AMD Ryzen 7040/8040 + NVIDIA RTX Laptop (HP Victus 15 Guide)

[![macOS](https://img.shields.io/badge/macOS-15%20Sequoia%20(Sealed%20SSV)-blue)](#)
[![OpenCore](https://img.shields.io/badge/OpenCore-1.0.3%2B-brightgreen)](#)
[![GPU](https://img.shields.io/badge/GPU-NVIDIA%20RTX%20Metal%203%20(NullMoth)-76b900)](#)
[![License](https://img.shields.io/badge/License-MIT%20%2F%20GPL--2.0-lightgrey)](LICENSE)

A complete, reproducible, **zero-OCLP (Sealed System Volume intact)** Hackintosh blueprint, sanitized OpenCore configuration templates (separated for **MUX-less** and **MUX dGPU-only** laptops), open-source patches, helper scripts, and AI-agent prompts for running **native macOS 15 Sequoia** alongside Windows 11 on modern **AMD Ryzen 7040/8040 (Zen 4) + NVIDIA RTX 20/30/40 Laptop** systems.

> **Reference Hardware Tested End-to-End:** HP Victus 15-fb2xxx — AMD Ryzen 5 8645HS (6C/12T Zen 4 Hawk Point), NVIDIA GeForce RTX 4050 Laptop GPU 6 GB (MUX-less), Realtek RTL8852BE Wi-Fi 6 + Bluetooth 5.x, Realtek ALC245 Audio, Realtek RTL8111 Ethernet, PCIe Gen4 NVMe dual-boot with Windows 11.

### Live Proof (macOS 15.8.3 Sequoia + RTX 4050 Metal 3 + True Retina 2x HiDPI)

| About This Mac (Name & Serial Redacted) | Internal Panel (`HP Victus Internal FHD` — 2x Retina HiDPI) |
| :---: | :---: |
| <img src="assets/about-this-mac.png" alt="About This Mac — AMD Ryzen 5 8645HS & NVIDIA RTX 4050 on macOS 15.8.3 Sequoia" height="420" /> | <img src="assets/displays-hidpi.png" alt="Displays Settings — HP Victus Internal FHD HiDPI" height="420" /> |

---

## Full Step-by-Step Tutorials

Choose your language for the complete installation, driver build, MUX vs MUX-less configuration, Wi-Fi/Bluetooth, Retina HiDPI, and NVMe dual-boot guide:

| Language | Full Tutorial Document |
|---|---|
| **Bahasa Indonesia** | [**docs/TUTORIAL-ID.md — Panduan Lengkap Instalasi macOS 15 Sequoia**](docs/TUTORIAL-ID.md) |
| **English** | [**docs/TUTORIAL-EN.md — Complete macOS 15 Sequoia Installation Guide**](docs/TUTORIAL-EN.md) |

### Additional Guides & AI Agent Prompts

- **Pre-Flight Compatibility & BIOS Checklist:** [docs/HARDWARE-CHECKLIST.md](docs/HARDWARE-CHECKLIST.md)
- **Battle-Tested Troubleshooting & Fixes:** [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
- **Download Manifest (Kexts, Drivers & Versions):** [efi-template/KEXTS-MANIFEST.md](efi-template/KEXTS-MANIFEST.md)
- **AI Agent Execution Prompts (Claude, Codex, Antigravity, Generic):** [prompts/README.md](prompts/README.md)

---

## Hardware Compatibility Snapshot

| Component | Reference Hardware | Status on macOS 15 Sequoia | Driver / Notes |
|---|---|---|---|
| **CPU** | AMD Ryzen 5 8645HS (Zen 4) | Working | OpenCore + AMD Vanilla Patches (adjust core count byte for 4/6/8/12/16C) |
| **dGPU** | NVIDIA GeForce RTX 4050 Laptop 6 GB | Working (Metal 3) | NullMoth v3.1 (see MUX vs MUX-less below; supports RTX 20/30/40/50 series) |
| **Internal Panel (MUX-less)** | 1080p eDP wired to AMD iGPU | Working (Metal 3 + 2x Retina HiDPI) | `PrimeBridge 0.7.1` + optional auto-external & HiDPI patch |
| **External Display (HDMI/DP)** | Direct dGPU output | Working (Native Hz Zero-Copy) | Direct hardware flips (`debug.nvaccel_iop_flip = 1`) |
| **Wi-Fi 6** | Realtek RTL8852BE (`10EC:B852`) | Working (`802.11ax`, No OCLP!) | Native Sequoia `AirportRTW V2.3.3` |
| **Bluetooth 5.x** | Realtek RTL8852BE (`0BDA:B85C`) | Working (Audio, BLE, Pairing) | `BlueToolFixup` + locally built `RTLBluetoothFirmware` (`RTBTCore` v2) |
| **Ethernet** | Realtek RTL8111 (1 Gbps) | Working | `RealtekRTL8111.kext` |
| **Audio** | Realtek ALC245 | Working (Speakers + 3.5mm Jack) | `AppleALC` (`layout-id = 11` on HP Victus 15) |
| **Touchpad & Keyboard** | I2C Precision Touchpad + PS/2 | Working | `VoodooI2C` (`-vi2c-force-polling`) + `VoodooPS2Controller` |
| **Battery & Brightness** | ACPI EC + Software Dimming | Working | `ECEnabler` + `SMCBatteryManager` + `MonitorControl` |
| **NVMe & USB** | PCIe Gen4 NVMe + AMD xHCI | Working (Full Speed) | `NVMeFix` + `KernReserveLow.efi` + `XhciNudge` (`xhcinudge=1`) |
| **Battery Mode & Fans** | VBIOS Battery Cap & Hardware EC | Normal (Hardware-Controlled) | RTX stays awake on MUX-less (~40–50 W); use `hidpi.sh off` on battery & optional BIOS `Fan Always On` ([see Troubleshooting](docs/TROUBLESHOOTING.md#12-performance-feels-choppy--battery-drains-quickly-when-unplugged-battery-mode)) |
| **Sleep / Hibernate** | Modern Standby (S0ix) | Disabled | S0ix sleep is unstable on AMD+RTX Hackintosh; keep `pmset sleep 0` |
| **AirDrop / Continuity / Handoff** | Apple Continuity | Not Supported | Requires native Broadcom Wi-Fi/BT hardware |

---

## MUX vs MUX-less — Which Path Applies to You?

Laptops with NVIDIA RTX GPUs fall into two physical display-wiring designs. Both paths are fully separated in our templates and tutorials:

| Feature | MUX-less / Optimus (e.g., HP Victus 15, IdeaPad Gaming, Acer Nitro) | MUX Switch in BIOS Discrete / dGPU-only Mode (e.g., Legion Pro, ROG, Omen) |
|---|---|---|
| **Internal Screen Wiring** | Wired to AMD iGPU (dGPU has no direct internal eDP wire) | Wired directly to NVIDIA RTX dGPU |
| **OpenCore Config Template** | [`efi-template/config-muxless.plist`](efi-template/config-muxless.plist) | [`efi-template/config-mux-dgpu.plist`](efi-template/config-mux-dgpu.plist) |
| **`PrimeBridge.kext`** | **Required** (copies RTX Metal 3 frames to internal panel) | **Disabled** (not needed!) |
| **AMD `Fix PAT` Kernel Patches** | **Disabled** (allows Write-Combining BAR0 copies) | **Enabled** (standard AMD Vanilla) |
| **Block `IONDRVSupport`** | **Enabled** (prevents boot FB conflict) | **Disabled** |
| **Extra `boot-args`** | `nvfbforce=1 nvcursor=0 -nvrmnoflip` (+ optional `primehz`, `nvfbhidpi=1`) | **None** (native scanout + HW cursor + zero-copy flips) |

Not sure which type your laptop has? Check [docs/HARDWARE-CHECKLIST.md](docs/HARDWARE-CHECKLIST.md) before starting!

---

## Disk & Storage Requirements

Plan your drives before touching any partition:

| Drive / Partition | Minimum Size | Recommended | Purpose |
|---|---|---|---|
| **1. USB Installer / Rescue Stick** | **16 GB** | **32 GB** (USB 3.0+) | macOS 15 Sequoia installer + OpenCore EFI (keep intact afterward as emergency rescue USB!) |
| **2. Optional Staging External SSD** *(Highly Recommended)* | **128 GB** | **256 GB** USB-C/3.2 SSD | Safest workflow: install macOS, build GPU/Wi-Fi/BT drivers, and verify stability externally before touching your internal Windows NVMe |
| **3. Internal NVMe Free Partition** *(Dual-Boot with Windows 11)* | **100 GB** | **150–250 GB** | Dedicated macOS Sequoia APFS container alongside Windows 11 |
| **4. Shared EFI System Partition (ESP)** | **200 MB** (`>= 60 MB` free) | **260–500 MB** | Hosts `EFI/OC` (~45–55 MB) alongside untouched `EFI/Microsoft` (~30–40 MB). If Windows created a tiny 100 MB ESP, see the tutorial for creating a separate 300 MB FAT32 EFI partition |

---

## Repository Structure

```text
.
├── README.md                          # Project overview & quick links (you are here)
├── LICENSE                            # MIT license + GPL-2.0 & third-party notices
├── .gitignore                         # Blocks binaries, personal configs, firmware blobs
├── .github/ISSUE_TEMPLATE/            # Hardware success report & troubleshooting forms
├── assets/
│   ├── about-this-mac.png                 # Verified About This Mac screenshot (name & serial redacted)
│   ├── displays-hidpi.png                 # Verified Internal FHD Retina HiDPI screenshot
│   ├── milestone1-hello-victus.jpg        # Milestone 1 photo: macOS Setup Hello screen on HP Victus 15
│   └── milestone2-primebridge-victus.jpg  # Milestone 2 photo: RTX 4050 + PrimeBridge internal panel (redacted)
├── docs/
│   ├── TUTORIAL-ID.md                 # Full step-by-step guide (Bahasa Indonesia)
│   ├── TUTORIAL-EN.md                 # Full step-by-step guide (English)
│   ├── HARDWARE-CHECKLIST.md          # Pre-flight hardware audit, MUX check & BIOS table
│   └── TROUBLESHOOTING.md             # 13 real-world issues & verified fixes
├── efi-template/
│   ├── config-muxless.plist           # Sanitized OpenCore config for MUX-less laptops
│   ├── config-mux-dgpu.plist          # Sanitized OpenCore config for MUX dGPU-only laptops
│   ├── KEXTS-MANIFEST.md              # Official download links & versions for all kexts/drivers
│   └── ACPI/                          # Verified SSDT-*.aml files (HP Victus 15 Ryzen 8645HS)
├── patches/
│   ├── README.md                      # How to apply & build custom patches
│   ├── primebridge-bsd-patch-fix.patch       # Fixes macOS BSD patch TTY hang in build-nvrmfb.sh
│   ├── primebridge-auto-external-hidpi.patch # Auto zero-copy external monitor + 2x Retina HiDPI
│   └── RTLBluetoothFirmware-RTL8852BE/       # GPLv2 source (fetches official linux-firmware on make)
├── prompts/
│   ├── README.md                      # How to run this build with an AI coding agent
│   ├── PROMPT-CLAUDE.md               # Tailored prompt for Claude Code / Claude
│   ├── PROMPT-CODEX.md                # Tailored prompt for OpenAI Codex CLI
│   ├── PROMPT-ANTIGRAVITY.md          # Tailored prompt for Google Antigravity
│   └── PROMPT-GENERIC.md              # Universal prompt (Cursor, Windsurf, Cline, Gemini CLI)
└── scripts/
    ├── check-system.sh                # Read-only post-install health check
    ├── enable-hidpi.sh                # Auto-detects displays & installs HiDPI 2x overrides
    ├── disable-hidpi.sh               # Cleanly reverts HiDPI overrides
    ├── hidpi.py & hidpi.sh            # Live SkyLight 2x Retina switcher (15s auto-revert)
    ├── install-macports.sh            # Official notarized MacPorts installer (x86_64 Sequoia)
    ├── optimize-macos.sh              # Safe pmset power tweaks + disable macOS auto-upgrades
    └── windows-register-opencore.ps1  # Safe bcdedit UEFI entry helper for HP InsydeH2O BIOS
```

---

## Important Legal, Licensing & Privacy Notice

To keep this repository **100% legal, license-compliant, and safe**, the following files are **intentionally excluded** and must be fetched or generated by you locally:
1. **No NullMoth NVIDIA Driver Binaries:** NullMoth is licensed under PolyForm Noncommercial 1.0.0. Always download it directly from its official release channel.
2. **No Proprietary Realtek Firmware Blobs (`.bin`):** `patches/RTLBluetoothFirmware-RTL8852BE/embed_firmware.py` automatically downloads official `rtl8852bu_fw.bin` from `git.kernel.org/linux-firmware` when you run `make`.
3. **No Third-Party Compiled `.kext` or `.efi` Binaries:** Download fresh official builds via [efi-template/KEXTS-MANIFEST.md](efi-template/KEXTS-MANIFEST.md).
4. **Sanitized SMBIOS:** Both `config-*.plist` templates contain placeholder `SystemSerialNumber`, `MLB`, `SystemUUID`, and `ROM`. **You MUST generate unique values with [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) before signing into Apple services.**

---

## Build Journey & Social Updates

This entire build was documented live as it progressed on Threads (**[@ybaaal](https://www.threads.com/@ybaaal)**). Below are the two milestone updates from the original build (translated from Bahasa Indonesia to English):

1. **Milestone 1 — Initial macOS Sequoia Boot & Debugging Breakthrough** ([View on Threads](https://www.threads.com/@ybaaal/post/DgVgLRlEm1F))
   > *"Crazy Gemini Neon! Previously, trying to build and install macOS from Windows using Codex got stuck going back and forth for 3 days. Switching to Neon — prompting with Opus 5.5, executing with Neon (xhigh), and debugging for roughly 7 hours — pulled it off!"*

2. **Milestone 2 — Unlocking Internal Display Metal 3 on a MUX-less Laptop via `PrimeBridge`** ([View on Threads](https://www.threads.com/@ybaaal/post/DgXAPoFkR8l))
   > *"Update: This laptop is MUX-less, yet using the open-source [`PrimeBridge`](https://github.com/myvoow/PrimeBridge) project makes it possible to drive the internal display directly with the NVIDIA dGPU without needing an external monitor! (Prompt: Opus 5.5 | Execution: Neon xhigh)"*

3. **Final Verified Result (This Repository)**
   - Standalone internal NVMe dual-boot (**macOS 15.8.3 Sequoia `Sealed: Yes`** alongside untouched **Windows 11**), RTX 4050 Metal 3 + True 2x Retina HiDPI on the internal panel, native Sequoia Wi-Fi 6 (`AirportRTW V2.3.3`), full Bluetooth 5.x (`RTLBluetoothFirmware`), ALC245 internal speakers + headset, and reproducible bilingual guides & AI-agent prompts for everyone!

| Milestone 1 — First macOS Sequoia Boot on HP Victus 15 | Milestone 2 — RTX 4050 Metal 3 via `PrimeBridge` (MUX-less) |
| :---: | :---: |
| <img src="assets/milestone1-hello-victus.jpg" alt="macOS Sequoia Hello Setup Screen on HP Victus 15" height="420" /> | <img src="assets/milestone2-primebridge-victus.jpg" alt="HP Victus 15 Running RTX 4050 Metal 3 and PrimeBridge on Internal Display" height="420" /> |

---

## Credits & Upstream Projects

Massive thanks to the open-source Hackintosh & driver communities who made AMD Ryzen + NVIDIA RTX macOS possible:
- [Acidanthera](https://github.com/acidanthera) — OpenCorePkg, Lilu, VirtualSMC, AppleALC, WhateverGreen, BrcmPatchRAM, NVMeFix, RestrictEvents, VoodooPS2
- [AMD-OSX / AMD_Vanilla](https://github.com/AMD-OSX/AMD_Vanilla) — AMD Ryzen kernel patches
- **NullMoth Project** — Open-kernel NVIDIA RTX Metal 3 driver for macOS
- [myvoow/PrimeBridge](https://github.com/myvoow/PrimeBridge) — MUX-less Optimus framebuffer bridge for macOS
- [souissiak1-maker/AirportRTW](https://github.com/souissiak1-maker/AirportRTW) — Native macOS Sequoia Realtek RTL8852BE Wi-Fi 6 driver
- [bennetzakaria/RTLBluetoothFirmware](https://github.com/bennetzakaria/RTLBluetoothFirmware) & Linux Kernel `btrtl.c` authors — Realtek Bluetooth firmware upload architecture
- [MonkaKokosowa](https://github.com/MonkaKokosowa) — `KernReserveLow.efi` & `XhciNudge.kext`
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C), [USBToolBox](https://github.com/USBToolBox), [1Revenger1/ECEnabler](https://github.com/1Revenger1/ECEnabler), [dhinakg/AMFIPass](https://github.com/dhinakg/AMFIPass), [Mieze/RTL8111](https://github.com/Mieze/RTL8111_driver_for_OS_X), [MonitorControl](https://github.com/MonitorControl/MonitorControl), and [MacPorts](https://www.macports.org/)
