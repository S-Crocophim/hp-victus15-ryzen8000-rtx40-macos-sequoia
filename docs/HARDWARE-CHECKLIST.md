# Pre-Flight Hardware Compatibility, MUX Detection & BIOS Checklist

Complete this audit **in Windows** before downloading installers or shrinking any disk partition. Knowing your exact hardware IDs upfront prevents 90% of Hackintosh boot loops.

---

## 1. Compatibility Matrix (What Works With This Guide)

| Component | Supported / Recommended | Notes / Warnings |
|---|---|---|
| **CPU** | AMD Ryzen **7040 / 8040** Series (Zen 4: 7640HS, 7840HS, 8645HS, 8845HS, etc.) — also adaptable to Ryzen **6000 / 7000HX / 9000** | Must set your exact physical core count in `Kernel -> Patch` (`Force cpuid_cores_per_package`)! |
| **NVIDIA dGPU** | GeForce **RTX 20 / 30 / 40 / 50** Laptop GPU (Turing / Ampere / Ada / Blackwell) | Requires NullMoth v3.1+. Older GTX 10-series Pascal / Maxwell is **NOT** supported by NullMoth open-kernel driver. |
| **Wi-Fi Card** | **Realtek RTL8852BE** (`10EC:B852`) -> native Sequoia `AirportRTW V2.3.3` | Intel AX200/AX210 works via `AirportItlwm`/`itlwm`. MediaTek MT7921/MT7922 is **unsupported** (must swap card or use USB dongle). |
| **Bluetooth** | **Realtek RTL8852BE** (`0BDA:B85C` / `8852B`) -> `BlueToolFixup` + `RTLBluetoothFirmware` | Intel BT uses `IntelBluetoothFirmware` + `BlueToolFixup`. |
| **Audio Codec** | Realtek **ALC245** / ALC236 / ALC256 / ALC285 / ALC295 | Must find your exact `layout-id` in [AppleALC Supported Codecs](https://github.com/acidanthera/AppleALC/wiki/Supported-codecs). |
| **NVMe SSD** | WD SN740 / SN770, Kioxia, Kingston, Crucial, Samsung 970/980/990 | **Avoid** Samsung PM981 / PM981a / PM991 / Micron 2200S (known macOS NVMe panics). |

---

## 2. Run This Hardware Audit in Windows PowerShell

Open **Windows PowerShell** (standard user is fine for read-only inspection) and run:

```powershell
Write-Host "=== CPU & Physical Cores ==="
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors

Write-Host "`n=== GPUs (PCI Vendor/Device IDs) ==="
Get-CimInstance Win32_VideoController | Select-Object Name, PNPDeviceID

Write-Host "`n=== Wi-Fi & Ethernet PCI IDs ==="
Get-PnpDevice -Class Net -Status OK | Select-Object FriendlyName, InstanceId

Write-Host "`n=== Bluetooth USB VID/PID ==="
Get-PnpDevice -Class Bluetooth -Status OK | Select-Object FriendlyName, InstanceId

Write-Host "`n=== Audio Codec (HDAUDIO VEN/DEV) ==="
Get-PnpDevice -Class MEDIA -Status OK | Select-Object FriendlyName, InstanceId

Write-Host "`n=== Disks & Partition Styles ==="
Get-Disk | Select-Object Number, FriendlyName, PartitionStyle, @{N='SizeGB';E={[math]::Round($_.Size/1GB,1)}}
```

Save the output! You will need these exact IDs both for manual configuration and if you use our [AI Agent Prompts](../prompts/README.md).

---

## 3. How to Detect Whether Your Laptop is MUX or MUX-less

Do **NOT** guess this — your OpenCore `config.plist` and GPU setup branch completely depending on this!

### Method A — NVIDIA Control Panel (Fastest)
1. Open **NVIDIA Control Panel** -> **Configure Surround, PhysX**.
2. Look at the diagram showing which GPU icon connects to **Laptop Display**:
   - **Laptop Display is under `AMD Radeon(TM) Graphics`**, while HDMI/USB-C is under `NVIDIA GeForce RTX`:
     -> Your laptop is **currently MUX-less (Optimus / Hybrid)**.
     -> Check your BIOS or vendor app (OMEN Gaming Hub / Lenovo Vantage / Armoury Crate) to see if a **"Discrete GPU Only"** (MUX) toggle exists!
   - **Laptop Display is directly under `NVIDIA GeForce RTX`** (or you switched BIOS to **Discrete Only**):
     -> Your laptop is **MUX (dGPU-only)**! Use `config-mux-dgpu.plist` and skip `PrimeBridge`.

### Method B — BIOS Check
Reboot into BIOS (`F10` on HP, `F2` on Lenovo/ASUS/Acer) and look for **Graphics Switcher / Display Mode / GPU Working Mode**:
- If it has **Discrete** vs **Hybrid / MSHybrid** -> Switching to **Discrete** gives you **MUX dGPU-only** mode (simplest, fastest, native flips on internal screen!).
- If there is **no GPU switcher** in BIOS (e.g., HP Victus 15-fb2xxx) -> Your laptop is physically **MUX-less**. Use `config-muxless.plist` + `PrimeBridge`.

---

## 4. Check BitLocker & EFI Partition Free Space (Windows Admin PowerShell)

Before resizing partitions or touching the NVMe EFI System Partition:

```powershell
# 1. Check BitLocker / Device Encryption (MUST be Decrypted / Off before shrinking!)
manage-bde -status

# 2. Check existing EFI partition size & free space (assign temporary letter S:, inspect, remove S:)
# Replace Disk 0 / Partition 1 if your EFI is on a different disk!
Get-Partition | Where-Object { $_.GptType -eq '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}' } | Format-Table DiskNumber, PartitionNumber, @{N='SizeMB';E={[math]::Round($_.Size/1MB,0)}}
```

- If **BitLocker is ON**: turn it off in Windows Settings (`Privacy & security -> Device encryption`) and wait until `Percentage Encrypted: 0.0%` before shrinking `C:`!
- If your EFI partition is **>= 200 MB** with **>= 60 MB free**, you can share it cleanly with `EFI/OC`.
- If your EFI partition is only **100 MB** (common on OEM Windows installs), **do NOT force OpenCore into a nearly-full 100 MB ESP** — create a separate **300 MB FAT32** EFI partition on your NVMe or keep OpenCore on a dedicated USB/separate ESP!

---

## 5. Required BIOS / UEFI Settings

| Setting | Value | Why |
|---|---|---|
| **Secure Boot** | **Disabled** | Required for OpenCore unsigned binaries & NullMoth |
| **Fast Boot** | **Disabled** | Ensures full USB & ACPI initialization during OpenCore boot |
| **SVM / AMD-V (Virtualization)** | Enabled (OK) | Fine to leave enabled; OpenCore `DisableIoMapper=True` handles IOMMU |
| **TPM / Pluton** | Enabled (OK for Windows 11!) | Keep enabled so Windows 11 stays happy! |
| **SATA / NVMe Mode** | **AHCI** (never RAID / VMD) | macOS cannot see RAID-mode NVMe drives |
| **Graphics Switcher (MUX laptops ONLY)** | **Discrete Only** (dGPU) | Enables direct native RTX scanout on internal display without `PrimeBridge` |
| **Wake on LAN / USB Wake** | Disabled (Recommended) | Prevents unexpected wake glitches |
