# RTLBluetoothFirmware (`RTBTCore` v2) for Realtek RTL8852BE Bluetooth

Open-source macOS IOKit kext (GPL-2.0-or-later) that uploads official Realtek `RTBTCore` v2 RAM firmware (`rtl8852bu_fw.bin`) to **Realtek RTL8852BE** USB Bluetooth controllers during boot, enabling full Bluetooth 5.x scanning, pairing, audio (A2DP/HFP), and BLE on macOS Sequoia alongside Acidanthera's `BlueToolFixup.kext`.

> **Licensing Notice:** Realtek's binary firmware (`rtl8852bu_fw.bin`) is **NOT** redistributed in this repository. Running `make` automatically downloads the official unmodified firmware directly from `git.kernel.org/linux-firmware` at build time and generates `RTLFirmwareData.hpp` locally (which is git-ignored).

## Why This Is Needed

With `BlueToolFixup.kext` alone, Realtek RTL8852BE Bluetooth shows `State: On` in System Settings, but the chip remains on its bare factory ROM (`0x8852 / 0x000B`, reported as `v34898 c11`), leaving the 2.4 GHz RF radio asleep (`0 Advertising Events` / infinite scanning). Uploading the RAM patch firmware via HCI vendor command `0xFC20` wakes the radio cleanly (`Firmware v61467 c17076` or newer).

## Prerequisites

- **macOS with Xcode Command Line Tools** installed:
  ```sh
  xcode-select --install
  ```
- **Acidanthera `BlueToolFixup.kext`** (from [BrcmPatchRAM](https://github.com/acidanthera/BrcmPatchRAM/releases)) already placed in `EFI/OC/Kexts/` and loaded **before** `RTLBluetoothFirmware.kext`.

## Check Your USB Vendor/Product ID First

By default, `Info.plist` targets HP's Realtek RTL8852BE Bluetooth USB ID:
- **Vendor ID (`idVendor`):** `0x0BDA` (`3034` decimal)
- **Product ID (`idProduct`):** `0xB85C` (`47196` decimal)

Check your own laptop's Bluetooth USB ID in macOS Terminal:
```sh
ioreg -p IOUSB -l | grep -E "USB Product Name|idVendor|idProduct" -B1 -A2
```

If your RTL8852BE / RTL8852B variant has a different Product ID (for example `0xB85B` = `47195`, `0x885C` = `34908`, `0x4853` = `18515`), convert the hex value to decimal and update `<key>idProduct</key>` inside `Info.plist` before building:
```sh
python3 -c 'print(0xB85B)'
```

## Build Instructions

```sh
cd patches/RTLBluetoothFirmware-RTL8852BE
make clean
make
```

What `make` does:
1. Runs `embed_firmware.py`, which fetches official `rtl8852bu_fw.bin` from `git.kernel.org/linux-firmware` into `fw/` and validates the `RTBTCore` v2 signature (`51 04 FD 77`).
2. Generates `RTLFirmwareData.hpp` locally.
3. Compiles `RTLBluetoothFirmware.cpp` + `kmod_info.c` with `clang++` (`-arch x86_64 -mkernel -fapple-kext`).
4. Produces `RTLBluetoothFirmware.kext` and verifies `_kmod_info` is exported.

## OpenCore Installation

1. Copy the built `RTLBluetoothFirmware.kext` into your EFI's `EFI/OC/Kexts/` folder.
2. Add it to `config.plist` -> `Kernel` -> `Add` in this exact order:
   1. `Lilu.kext`
   2. `BlueToolFixup.kext`
   3. `RTLBluetoothFirmware.kext`
3. Ensure these two NVRAM keys exist in `NVRAM` -> `Add` -> `7C436110-AB2A-4BBB-A880-FE41995C9F82` (already included in our `efi-template/*.plist`):
   - `bluetoothExternalDongleFailed` (`Data`): `00`
   - `bluetoothInternalControllerInfo` (`Data`): `0000000000000000000000000000` (14 zero bytes)
4. Reboot and verify:
   ```sh
   ioreg -l | grep -E "RTL-Status|RTLBluetoothFirmware"
   system_profiler SPBluetoothDataType | head -n 25
   ```
   Expected result: `"RTL-Status" = "firmware uploaded"` and `Firmware Version` upgraded from `v34898 c11` to `v61467 c17076` (or newer).

## Credits & License

- Derived from [bennetzakaria/RTLBluetoothFirmware](https://github.com/bennetzakaria/RTLBluetoothFirmware) with `RTBTCore` v2 parsing ported from Linux kernel `drivers/bluetooth/btrtl.c`.
- Licensed under **GNU General Public License v2.0 or later (`GPL-2.0-or-later`)** — see [LICENSE](LICENSE).
