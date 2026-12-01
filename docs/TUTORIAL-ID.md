# Panduan Lengkap Instalasi macOS 15 Sequoia — AMD Ryzen 7040/8040 + NVIDIA RTX Laptop (HP Victus 15 & Sejenisnya)

> **Versi Bahasa Inggris:** [TUTORIAL-EN.md](TUTORIAL-EN.md) | **Checklist Hardware:** [HARDWARE-CHECKLIST.md](HARDWARE-CHECKLIST.md) | **Troubleshooting:** [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | **Prompt AI Agent:** [../prompts/README.md](../prompts/README.md)

Panduan ini mendokumentasikan langkah demi langkah untuk menginstal **macOS 15 Sequoia (native, Sealed System Volume `Yes`, tanpa patch root OCLP)** secara dual-boot bersama Windows 11 di laptop berbasis **AMD Ryzen 7040/8040 (Zen 4) + NVIDIA GeForce RTX 20/30/40/50 Laptop**.

Panduan ini memisahkan secara tegas instruksi dan perintah untuk laptop **MUX (dGPU-only)** dan **MUX-less / Optimus** (seperti HP Victus 15), serta tidak memaksakan konfigurasi monitor khusus (seperti refresh rate 200 Hz) karena setiap layar memiliki kemampuan yang berbeda.

---

## Daftar Isi

1. [Kebutuhan Disk & Penyimpanan](#1-kebutuhan-disk--penyimpanan)
2. [Persiapan Hardware & Deteksi MUX vs MUX-less](#2-persiapan-hardware--deteksi-mux-vs-mux-less)
3. [Pengaturan BIOS / UEFI](#3-pengaturan-bios--uefi)
4. [Menyiapkan Installer macOS 15 Sequoia & Folder EFI OpenCore](#4-menyiapkan-installer-macos-15-sequoia--folder-efi-opencore)
5. [Instalasi Awal macOS 15 Sequoia (Tahap Boot Installer)](#5-instalasi-awal-macos-15-sequoia-tahap-boot-installer)
6. [Instalasi Driver GPU NVIDIA RTX (NullMoth v3.1) — MUX vs MUX-less](#6-instalasi-driver-gpu-nvidia-rtx-nullmoth-v31--mux-vs-mux-less)
7. [Wi-Fi 6 Native Sequoia & Bluetooth 5.x (Realtek RTL8852BE)](#7-wi-fi-6-native-sequoia--bluetooth-5x-realtek-rtl8852be)
8. [Audio (AppleALC), Brightness (MonitorControl) & Optimasi Sistem](#8-audio-applealc-brightness-monitorcontrol--optimasi-sistem)
9. [Mengaktifkan True Retina 2x HiDPI (Opsional, Sangat Disarankan untuk 1080p)](#9-mengaktifkan-true-retina-2x-hidpi-opsional-sangat-disarankan-untuk-1080p)
10. [Migrasi Dual-Boot ke NVMe Internal Bersama Windows 11](#10-migrasi-dual-boot-ke-nvme-internal-bersama-windows-11)
11. [Dev Tools (MacPorts) & Verifikasi Akhir](#11-dev-tools-macports--verifikasi-akhir)

---

## 1. Kebutuhan Disk & Penyimpanan

Siapkan media penyimpanan sesuai skenario yang kamu pilih sebelum menyentuh partisi Windows:

| Media / Partisi | Ukuran Minimum | Ukuran Disarankan | Fungsi |
|---|---|---|---|
| **1. Flashdisk USB Installer / Rescue** | **16 GB** | **32 GB** (USB 3.0+) | Menampung OpenCore EFI + macOS 15 Sequoia Recovery/Installer. **Simpan flashdisk ini sebagai Rescue USB** jika sewaktu-waktu butuh rollback EFI! |
| **2. SSD Eksternal Staging *(Opsional, Sangat Disarankan)*** | **128 GB** | **256 GB** (USB-C / USB 3.2) | Jalur paling aman: instal macOS, install NullMoth, build PrimeBridge & Bluetooth sampai 100% stabil di SSD luar dulu, baru clone ke NVMe internal tanpa risiko merusak Windows! |
| **3. Partisi Kosong di NVMe Internal *(Dual-Boot)*** | **100 GB** | **150 – 250 GB** | Wadah APFS khusus macOS 15 Sequoia berdampingan dengan Windows 11. (Instalasi bersih + Xcode CLT + aplikasi harian memakan ~45–60 GB). |
| **4. EFI System Partition (ESP) NVMe** | **200 MB** (`>= 60 MB` kosong) | **260 – 500 MB** | Menampung `EFI/OC` (~45–55 MB) bersama `EFI/Microsoft` (~30–40 MB). Jika ESP bawaan Windows hanya 100 MB, buat partisi FAT32 EFI terpisah sebesar 300 MB. |

> **Catatan:** Kamu **tetap bisa** langsung instal ke partisi NVMe internal hanya dengan **1× Flashdisk 16–32 GB** tanpa SSD eksternal staging — pastikan saja kamu selalu mem-backup folder `EFI` Windows sebelum menyentuh NVMe!

---

## 2. Persiapan Hardware & Deteksi MUX vs MUX-less

Jalankan audit hardware di Windows PowerShell sesuai [HARDWARE-CHECKLIST.md](HARDWARE-CHECKLIST.md) dan catat:
1. **Jumlah core fisik CPU** (misal Ryzen 5 8645HS = `6` core; Ryzen 7 8845HS = `8` core).
2. **Tipe jalur layar laptop kamu:**
   - **MUX (Discrete / dGPU-only):** Layar laptop terhubung langsung ke NVIDIA RTX (atau BIOS menyediakan opsi *Discrete GPU Only*).
   - **MUX-less (Optimus / Hybrid):** Layar internal terhubung ke AMD iGPU (tidak ada opsi *Discrete Only* di BIOS, contohnya **HP Victus 15**).
3. **Status BitLocker Windows:** Wajib **OFF / Decrypted (`0%`)** sebelum mengecilkan partisi `C:`.
4. **PCI/USB ID Wi-Fi, Bluetooth, dan Audio Codec** milik laptopmu.

---

## 3. Pengaturan BIOS / UEFI

Masuk ke BIOS (HP: tekan `F10`, Lenovo/ASUS/Acer: `F2`/`Del`) lalu atur:

- **Secure Boot:** `Disabled`
- **Fast Boot:** `Disabled`
- **SATA / NVMe Mode:** `AHCI` (jangan RAID / VMD)
- **TPM 2.0 / Pluton:** Biarkan `Enabled` (agar Windows 11 tetap berjalan normal)
- **SVM / Virtualization:** Boleh tetap `Enabled`
- **KHUSUS Laptop MUX:** Ubah **Graphics Switcher / GPU Mode** ke **`Discrete GPU Only`** (dGPU-only).
- **KHUSUS Laptop MUX-less:** Tidak ada opsi ini di BIOS; lanjut ke tahap berikutnya.

---

## 4. Menyiapkan Installer macOS 15 Sequoia & Folder EFI OpenCore

> **Mengapa tidak ada file `.kext`, `.efi`, atau NullMoth siap pakai di repo ini?**
> Untuk keamanan supply-chain dan kepatuhan lisensi (terutama NullMoth yang berlisensi *PolyForm Noncommercial* dan firmware biner Realtek), semua biner pihak ketiga harus kamu unduh langsung dari sumber resminya sesuai daftar di [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md).

### 4.1 Membuat USB Installer macOS 15 Sequoia (dari Windows)

1. Unduh [OpenCorePkg Release](https://github.com/acidanthera/OpenCorePkg/releases) (versi `1.0.3` atau lebih baru) dan ekstrak.
2. Siapkan recovery image **macOS 15 Sequoia** menggunakan script resmi OpenCore (`Utilities/macrecovery/macrecovery.py`):
   ```powershell
   # Jalankan di PowerShell dari dalam folder OpenCorePkg\Utilities\macrecovery
   # macOS 15 Sequoia Board-ID & MLB resmi dari dokumentasi Dortania:
   python3 .\macrecovery.py -b Mac-7BA5B2D9E42DDD94 -m 00000000000000000 download
   ```
   *(Atau jika kamu punya akses ke Mac lain, buat offline installer penuh dengan `createinstallmedia` — jauh lebih cepat dan tidak butuh internet saat instalasi!)*
3. Format Flashdisk USB (≥ 16 GB) sebagai **GPT + FAT32** (beri label `OPENCORE`), lalu salin:
   - Folder `com.apple.recovery.boot/` (hasil `macrecovery.py`) ke root flashdisk.
   - Folder `X64/EFI/` dari OpenCorePkg ke root flashdisk (`EFI/BOOT` dan `EFI/OC`).

### 4.2 Mengisi Driver, ACPI, dan Kext ke `EFI/OC/`

Buka [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md) dan salin file resmi berikut ke USB `EFI/OC/`:

1. **`EFI/OC/ACPI/`:**
   - Untuk **HP Victus 15-fb2xxx (Ryzen 8645HS)**: salin seluruh `.aml` dari folder [`efi-template/ACPI/`](../efi-template/ACPI/).
   - Untuk **model laptop lain**: buat sendiri `SSDT-EC.aml`, `SSDT-PLUG-ALT.aml`, dan `SSDT-RTCAWAC.aml` dari DSDT Windows kamu menggunakan [SSDTTime](https://github.com/corpnewt/SSDTTime), lalu tambahkan `SSDT-USBX.aml`, `SSDT-XOSI.aml`, dan `SSDT-ALIBFix.aml`.
2. **`EFI/OC/Drivers/`:**
   - `OpenRuntime.efi`, `OpenCanopy.efi`, `ResetNvramEntry.efi`, `HfsPlus.efi`, dan **`KernReserveLow.efi`** (krusial untuk mencegah USB putus-nyambung di AMD Ryzen!).
3. **`EFI/OC/Kexts/`:**
   - Unduh semua kext inti dari tabel di [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md):
     - Wajib semua laptop: `Lilu`, `AMFIPass`, `AppleALC`, `AppleMCEReporterDisabler`, `ECEnabler`, `NVMeFix`, `RestrictEvents`, `VirtualSMC`, `SMCBatteryManager`, `USBToolBox`, `UTBDefault` (atau `UTBMap` buatanmu di Windows), `VoodooI2C` + `VoodooI2CHID`, `VoodooPS2Controller`, `WhateverGreen`, `XhciNudge`.
     - Sesuai kartu jaringan/BT kamu: `RealtekRTL8111`, **`AirportRTW` V2.3.3 Sequoia-native** (untuk RTL8852BE), `BlueToolFixup` (dari BrcmPatchRAM).
     - `PrimeBridge.kext` dan `RTLBluetoothFirmware.kext` **belum perlu ada** saat boot installer pertama — keduanya akan kita build langsung di macOS pada Langkah 6 & 7!

#### 4.2b Mapping Port USB di Windows (`USBToolBox` — Disarankan untuk Laptop Non-Victus)
macOS membatasi maksimal 15 port per USB controller. `UTBDefault.kext` sering cukup untuk boot awal, tetapi membuat `UTBMap.kext` khusus laptopmu di Windows memastikan Webcam, Bluetooth internal, dan semua port USB-A/USB-C bekerja stabil:
1. Unduh **`Windows.exe`** dari [USBToolBox Tool Releases](https://github.com/USBToolBox/tool/releases) dan jalankan di Windows.
2. Pilih **`D` (Discover Ports)** -> colokkan flashdisk USB 2.0 dan USB 3.0 satu per satu ke **semua** port USB-A dan USB-C laptopmu (termasuk bolak-balik untuk USB-C!).
3. Kembali (`B`) -> pilih **`S` (Select Ports and Build Kext)** -> pastikan port internal (Bluetooth & Webcam) bertipe **`255` (Internal)** dan total port aktif `<= 15` -> tekan **`K`** untuk menghasilkan `UTBMap.kext`.
4. Salin `UTBMap.kext` ke `EFI/OC/Kexts/` menggantikan `UTBDefault.kext` (tetap pertahankan `USBToolBox.kext` di atasnya!).

### 4.3 Memilih & Menyesuaikan `config.plist`

*(Penjelasan detail setiap flag `boot-args` bisa dilihat di Bagian 6 [`efi-template/KEXTS-MANIFEST.md`](../efi-template/KEXTS-MANIFEST.md).)*

Salin salah satu template ke `EFI/OC/config.plist` (rename menjadi `config.plist`):
- Laptop **MUX-less (Optimus)**: mulai dari [`efi-template/config-muxless.plist`](../efi-template/config-muxless.plist)
- Laptop **MUX (BIOS Discrete Only)**: mulai dari [`efi-template/config-mux-dgpu.plist`](../efi-template/config-mux-dgpu.plist)

Buka `EFI/OC/config.plist` menggunakan [ProperTree](https://github.com/corpnewt/ProperTree) dan lakukan **4 penyesuaian wajib** ini sebelum boot pertama:

1. **Generate SMBIOS Unik (WAJIB!):**
   - Jalankan [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS), pilih model **`MacBookPro16,2`**.
   - Ganti placeholder `SystemSerialNumber`, `MLB`, `SystemUUID`, dan `ROM` (6 byte MAC address unik) di `PlatformInfo -> Generic`. **Jangan pernah boot dengan nilai placeholder!**
2. **Sesuaikan Jumlah Core Fisik CPU (AMD Vanilla Patches):**
   - Di `Kernel -> Patch`, cari 3 patch bernama `algrey - Force cpuid_cores_per_package`.
   - Template bawaan memakai **`06`** (6 core fisik, contoh Ryzen 5 8645HS / 7640HS).
   - Jika CPU kamu **8 core** (Ryzen 7 8845HS / 7840HS), ubah byte ke-2 `Replace` dari `06` -> **`08`** (4 core = `04`, 12 core = `0C`, 16 core = `10`).
3. **Verifikasi Kext yang Belum Dibuild:**
   - Pada tahap instalasi awal (sebelum NullMoth & Bluetooth dibuild), pastikan di `Kernel -> Add`:
     - `PrimeBridge.kext` -> **`Enabled = False`**
     - `RTLBluetoothFirmware.kext` -> **`Enabled = False`** (aktifkan nanti setelah dibuild di Langkah 7)
     - `VoodooPS2Controller.kext/Contents/PlugIns/VoodooInput.kext` -> **`Enabled = False`** (agar tidak bentrok dengan `VoodooInput` milik `VoodooI2C`!)
4. **Penyesuaian Sementara Khusus Boot Installer (Tahap 5):**
   - Tambahkan `-v` ke `NVRAM -> Add -> 7C436110... -> boot-args` agar teks verbose terlihat jika ada error.
   - **Khusus MUX-less saat boot Installer PERTAMA (sebelum NullMoth terpasang):**
     - Set sementara `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`False`**
     - Hapus sementara `nvfbforce=1 nvcursor=0 -nvrmnoflip` dari `boot-args` (agar layar internal laptop menampilkan macOS Recovery Installer via framebuffer UEFI standar!).
     - Kita akan mengaktifkannya kembali di Langkah 6B setelah NullMoth + PrimeBridge siap.

---

## 5. Instalasi Awal macOS 15 Sequoia (Tahap Boot Installer)

1. Colokkan Flashdisk USB OpenCore (dan SSD Eksternal Staging jika kamu memakai metode staging).
2. Nyalakan laptop -> tekan menu Boot UEFI (**HP: `F9`**, Lenovo: `F12`, ASUS: `Esc`/`F8`) -> pilih Flashdisk OpenCore.
3. Di menu OpenCore, pilih **macOS Installer / Recovery**.
4. Buka **Disk Utility** -> klik *View -> Show All Devices*:
   - **Jika instal ke SSD Eksternal Staging:** pilih drive SSD eksternal -> klik *Erase* -> Format: **APFS**, Scheme: **GUID Partition Map**, Nama: `Macintosh HD`.
   - **Jika instal langsung ke Partisi NVMe Internal:** **JANGAN** erase seluruh disk NVMe! Pilih hanya partisi kosong (≥ 100 GB) yang sudah kamu shrink dari Windows -> klik *Erase* -> Format: **APFS**.
5. Tutup Disk Utility -> klik **Install macOS Sequoia** -> pilih volume APFS target.
6. Laptop akan reboot 2–3 kali secara otomatis (di OpenCore picker, pilih `macOS Installer` sampai berubah menjadi nama volume macOS-mu).
7. Selesaikan setup awal macOS (buat akun user). Pada tahap ini tampilan masih tanpa akselerasi GPU (VESA/GOP) — ini normal!

> **PENTING sebelum lanjut ke Langkah 6:** Simpan salinan folder `EFI` yang berhasil boot ini sebagai backup (`EFI-working-baseline.zip`). Setiap kali kamu mengubah `config.plist`, ubah **1 hal logis per reboot**!

---

## 6. Instalasi Driver GPU NVIDIA RTX (NullMoth v3.1) — MUX vs MUX-less

### 6.0 Langkah Bersama (Semua Laptop: MUX & MUX-less)

1. Unduh paket resmi **NullMoth NVIDIA Driver v3.1** (atau versi kompatibel terbaru untuk macOS 15 Sequoia) dari halaman rilis resminya dan ekstrak di macOS (misal di `~/Downloads/nullmoth-nvidia-3.1/`).
2. Buka Terminal di macOS dan instal paket dasar NullMoth **TANPA** flag `--hybrid`:
   ```sh
   cd ~/Downloads/nullmoth-nvidia-3.1
   sudo ./nullmoth-setup.sh
   ```
   *(Tunggu hingga instalasi `/Library/Extensions/{NVRM,NVAccel,NVRMFB,NVRMAGDC}.kext` dan rebuild Auxiliary Kernel Collection `kmutil` selesai dengan `RESULT ok`.)*

Sekarang **PILIH SALAH SATU JALUR DI BAWAH INI** sesuai arsitektur laptop kamu!

---

### Jalur A — Laptop dengan MUX Switch (Mode BIOS Discrete / dGPU-only)

Jika layar laptopmu terhubung langsung ke NVIDIA RTX (mode BIOS **Discrete GPU Only**):

1. **Jangan** instal `PrimeBridge` dan **jangan** jalankan `--hybrid copy`!
2. Mount EFI kamu dan pastikan `EFI/OC/config.plist` mengikuti [`efi-template/config-mux-dgpu.plist`](../efi-template/config-mux-dgpu.plist):
   - `Kernel -> Add -> PrimeBridge.kext` = **`False`**
   - `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`False`**
   - `Kernel -> Patch`: `algrey | _mtrr_update_action | fix PAT | 10.13+` dan `Algrey / Zormeister | _mtrr_update_action | Fix PAT | 15.0+` = **`True`**
   - `boot-args` (bersih tanpa flag PrimeBridge):
     ```text
     keepsyms=1 -vi2c-force-polling nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 npci=0x3000 nvfb=1 nvaccel=1 gfxrst=4 xhcinudge=1
     ```
3. Validasi plist sebelum reboot:
   ```sh
   plutil -lint /Volumes/EFI/EFI/OC/config.plist
   ```
4. **Reboot!** Layar internal laptop maupun monitor eksternal langsung menggunakan akselerasi **NVIDIA RTX Metal 3** dengan hardware cursor & zero-copy page flips di refresh rate native layarmu!
5. Verifikasi di Terminal:
   ```sh
   system_profiler SPDisplaysDataType | grep -E "Chipset|VRAM|Metal|Resolution"
   sysctl debug.nvaccel_iop_flip debug.nvaccel_iop_flips
   ```

---

### Jalur B — Laptop MUX-less / Optimus (Contoh: HP Victus 15)

> **PERINGATAN KRITIS:** Pada NullMoth v3.1, **JANGAN** jalankan `nullmoth-setup.sh --hybrid copy` (`NMGopFB` v2.9 memiliki bug upstream `#555` yang menyebabkan kernel panic saat boot!). Gunakan **`PrimeBridge`** sebagai gantinya.

#### Langkah 6B.1 — Instal Xcode Command Line Tools
Diperlukan untuk mengompilasi `PrimeBridge.kext` dan mem-patch `NVRMFB.kext`:
```sh
xcode-select --install
# Verifikasi setelah selesai:
clang --version
```

#### Langkah 6B.2 — Clone `PrimeBridge v0.7.1` & Terapkan Patch
```sh
git clone --branch v0.7.1 --depth 1 https://github.com/myvoow/PrimeBridge.git ~/PrimeBridge
cd ~/PrimeBridge

# 1. WAJIB di macOS: perbaikan BSD patch --batch agar build-nvrmfb.sh tidak hang!
patch -p1 --batch --fuzz=0 -i /path/ke/repo/patches/primebridge-bsd-patch-fix.patch

# 2. OPSIONAL (Sangat Disarankan):
#    - Auto-detect monitor eksternal HDMI/DP -> zero-copy native refresh rate (panel internal dimatikan hitam, 0% CPU)
#    - Dukungan downscaler True Retina 2x HiDPI (nvfbhidpi=1) untuk layar internal laptop
patch -p1 --batch --fuzz=0 -i /path/ke/repo/patches/primebridge-auto-external-hidpi.patch
```

#### Langkah 6B.3 — Build `PrimeBridge.kext` dan Patched `NVRMFB` / `NVAccel`
1. Kompilasi `PrimeBridge.kext`:
   ```sh
   cd ~/PrimeBridge/PrimeBridge-source
   ./build.sh
   # Hasil: ~/PrimeBridge/PrimeBridge-source/dist/PrimeBridge.kext
   ```
2. Build & pasang `NVRMFB.kext` + `NVAccel.kext` yang mendukung `nvfbforce=1` terhadap tarball NullMoth 3.1 yang sudah kamu unduh:
   ```sh
   cd ~/PrimeBridge
   # Sesuaikan path ke tarball nullmoth-nvidia-3.1.tar.gz milikmu:
   sudo ./install-nvrmfb.sh ~/Downloads/nullmoth-nvidia-3.1.tar.gz
   ```
   *(Script ini membangun kext patch, memverifikasi unit test `test_nvfbforce.py`, memasangnya ke `/Library/Extensions`, dan merebuild Auxiliary Kernel Collection secara otomatis.)*

#### Langkah 6B.4 — Konfigurasi `EFI/OC/config.plist` (MUX-less)
Mount partisi EFI kamu lalu:
1. Salin `~/PrimeBridge/PrimeBridge-source/dist/PrimeBridge.kext` ke `EFI/OC/Kexts/PrimeBridge.kext`.
2. Pastikan setting berikut aktif sesuai [`efi-template/config-muxless.plist`](../efi-template/config-muxless.plist):
   - `Kernel -> Add -> PrimeBridge.kext` = **`True`** (posisi terakhir setelah `WhateverGreen` & `XhciNudge`)
   - `Kernel -> Block -> com.apple.iokit.IONDRVSupport` = **`True`** *(mencegah `IONDRVFramebuffer` merebut index 0 dari `NVRMFB`!)*
   - `Kernel -> Patch`: **Matikan (`Enabled = False`)** semua patch `Fix PAT` (`_mtrr_update_action`)! *(Wajib mati agar AMD PAT Write-Combining aktif — mempercepat transfer layar `PrimeBridge` hingga 10× lebih kencang!)*
   - `NVRAM -> Add -> 7C436110... -> boot-args`:
     ```text
     keepsyms=1 -vi2c-force-polling nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 npci=0x3000 nvfb=1 nvaccel=1 nvfbforce=1 nvcursor=0 -nvrmnoflip gfxrst=4 xhcinudge=1
     ```
3. Validasi dengan `plutil -lint /Volumes/EFI/EFI/OC/config.plist` lalu **Reboot**!

#### Langkah 6B.5 — Verifikasi & Penyesuaian Refresh Rate Panel Internal (Opsional)
Setelah masuk desktop macOS di layar internal laptop:
```sh
~/PrimeBridge/doctor.sh
system_profiler SPDisplaysDataType | grep -E "Chipset|VRAM|Metal|Resolution"
```
Target: `Metal Support: Metal 3` dan `doctor.sh` menampilkan `all good` (`PA6 WC`).

- **Tips Refresh Rate Panel Internal:**
  - Jika `doctor.sh` mendeteksi panel 120 Hz atau 144 Hz, kamu dapat menjalankan ulang `sudo ./install-nvrmfb.sh` agar forced EDID naik ke setengah refresh rate panel (misal `71.87 Hz` pada panel 144 Hz).
  - Tambahkan `primehz=<2x forced Hz>` di `boot-args` agar `PrimeBridge` tidak menjatuhkan frame (contoh: `primehz=120` untuk layar forced 60 Hz, atau `primehz=144` untuk layar forced ~72 Hz).
- **Tips Monitor Eksternal (HDMI / USB-C DP):**
  - Jika kamu memasang `primebridge-auto-external-hidpi.patch`, cukup colokkan monitor eksternal sebelum boot (atau saat nyala) — macOS otomatis mendeteksi monitor fisikmu di refresh rate native-nya (60/75/120/144/165+ Hz sesuai spesifikasi monitormu) dengan zero-copy page flip (`0%` beban CPU PrimeBridge)!

---

## 7. Wi-Fi 6 Native Sequoia & Bluetooth 5.x (Realtek RTL8852BE)

### 7.1 Wi-Fi 6 (`AirportRTW V2.3.3` — Native Sequoia, Tanpa OCLP!)
- **Jebakan yang harus dihindari:** Jangan pakai `AirportRTW v2.0.0` (stack Ventura legacy `IOSkywalkFamily` / `IO80211FamilyLegacy`) karena di Sequoia daftar jaringan Wi-Fi akan kosong (`EINVAL 22`).
- Unduh rilis **Sequoia Native (`AirportRTW V2.3.3+`)** dari [souissiak1-maker/AirportRTW](https://github.com/souissiak1-maker/AirportRTW/releases).
- Taruh `AirportRTW.kext` di `EFI/OC/Kexts/` dan aktifkan di `config.plist` setelah `AMFIPass.kext`.
- Pastikan tidak ada `IOSkywalkFamily.kext` / `IO80211FamilyLegacy.kext` yang aktif.
- Reboot -> Wi-Fi 6 (`802.11ax`) langsung aktif native dengan Sealed System Volume tetap utuh!

### 7.2 Bluetooth 5.x (`BlueToolFixup` + Build Lokal `RTLBluetoothFirmware`)
Dengan `BlueToolFixup.kext` saja, chip Realtek RTL8852BE (`0BDA:B85C`) akan menyala di ROM pabrik (`v34898 c11`) dan tidak bisa menemukan perangkat apa pun. Kita perlu membangun `RTLBluetoothFirmware.kext` lokal agar firmware RAM resmi dari `linux-firmware` diunggah saat boot.

1. Cek USB Vendor/Product ID Bluetooth kamu di macOS Terminal:
   ```sh
   ioreg -p IOUSB -l | grep -E "USB Product Name|idVendor|idProduct" -B1 -A2
   ```
   *(HP Victus 15: `idVendor = 0x0BDA` (`3034`), `idProduct = 0xB85C` (`47196`). Jika `idProduct` milikmu berbeda, sesuaikan angka desimalnya di `patches/RTLBluetoothFirmware-RTL8852BE/Info.plist`!)*
2. Kompilasi kext (script `embed_firmware.py` otomatis mengunduh `rtl8852bu_fw.bin` resmi dari `git.kernel.org/linux-firmware`):
   ```sh
   cd /path/ke/repo/patches/RTLBluetoothFirmware-RTL8852BE
   make clean
   make
   ```
3. Salin `RTLBluetoothFirmware.kext` ke `EFI/OC/Kexts/` bersama `BlueToolFixup.kext` (dari [BrcmPatchRAM](https://github.com/acidanthera/BrcmPatchRAM/releases)).
4. Pastikan urutan load di `Kernel -> Add` adalah:
   1. `Lilu.kext`
   2. `BlueToolFixup.kext`
   3. `RTLBluetoothFirmware.kext`
5. Pastikan kedua key NVRAM Bluetooth sudah ada di `config.plist` (sudah tersedia di template kami):
   - `bluetoothExternalDongleFailed` = `00`
   - `bluetoothInternalControllerInfo` = `0000000000000000000000000000`
6. Reboot dan verifikasi:
   ```sh
   ioreg -l | grep -E "RTL-Status"
   system_profiler SPBluetoothDataType | grep -E "State:|Firmware Version:"
   ```
   Hasil sukses: `"RTL-Status" = "firmware uploaded"` dan `Firmware Version` naik ke `v61467 c17076` (atau lebih baru)!

---

## 8. Audio (AppleALC), Brightness (MonitorControl) & Optimasi Sistem

### 8.1 Audio (`AppleALC`)
- Template kami memakai **`layout-id = 11`** pada `DeviceProperties -> Add -> PciRoot(0x0)/Pci(0x8,0x1)/Pci(0x0,0x6)` — ini khusus **HP Victus 15 (Realtek ALC245)** yang menyalakan **speaker internal (`Node 0x14` + EAPD) sekaligus jack headset 3.5mm (`Node 0x21`)**.
- **Jika laptopmu bukan HP Victus 15:** cek PCI path audio HD milikmu via [Hackintool](https://github.com/benbaker76/Hackintool) atau `gfxutil`, lalu uji `layout-id` untuk codec-mu dari [AppleALC Wiki](https://github.com/acidanthera/AppleALC/wiki/Supported-codecs).

### 8.2 Kontrol Kecerahan Layar (`MonitorControl`)
Pada laptop MUX-less (`PrimeBridge`), tombol brightness hardware sering tidak mengontrol backlight AMD iGPU secara langsung. Instal [MonitorControl](https://github.com/MonitorControl/MonitorControl/releases) untuk dimming layar internal yang mulus (termasuk shortcut keyboard brightness!).

### 8.3 Power Management (`pmset`) & Blokir Auto-Update macOS 26
Jalankan script optimasi bawaan repo untuk mematikan sleep S0ix yang tidak stabil di AMD+RTX dan **mencegah macOS mengunduh/upgrade otomatis ke macOS 26 Tahoe** (yang akan merusak NullMoth & Wi-Fi!):
```sh
sudo sh /path/ke/repo/scripts/optimize-macos.sh
```

---

## 9. Mengaktifkan True Retina 2x HiDPI (Opsional, Sangat Disarankan untuk 1080p)

Teks di layar 1080p 1x LoDPI pada macOS Sequoia sering terlihat tipis/kurang tajam karena Apple sudah menghapus subpixel font smoothing. Kamu bisa mengaktifkan **True 2x Retina HiDPI** (rendering 4K `3840x2160` -> UI `1920x1080 @ 2x`, atau `1600x900 @ 2x` / `1440x810 @ 2x`):

1. *(Khusus MUX-less)* Pastikan `PrimeBridge.kext` sudah dibuild dengan `patches/primebridge-auto-external-hidpi.patch`.
2. Tambahkan **`nvfbhidpi=1`** ke `boot-args` di `EFI/OC/config.plist`.
3. Jalankan script auto-detect Display Override:
   ```sh
   sudo sh /path/ke/repo/scripts/enable-hidpi.sh
   ```
4. **Reboot** macOS.
5. Gunakan live switcher `hidpi.sh` (dilengkapi **auto-revert otomatis 15 detik** jika tampilan tidak cocok!):
   ```sh
   # Lihat daftar mode Retina 2x yang tersedia:
   sh /path/ke/repo/scripts/hidpi.sh list

   # Coba 1920x1080 Retina 2x (4K UHD -> 1080p downscale 2x2):
   sh /path/ke/repo/scripts/hidpi.sh 1920
   # Atau 1600x900 / 1440x810 Retina 2x (lebih lega di layar 15.6"):
   sh /path/ke/repo/scripts/hidpi.sh 1600
   ```
   Ketik `y` lalu Enter dalam 15 detik untuk menyimpan permanen. Jika ingin batal kapan saja, jalankan `sh scripts/hidpi.sh off` atau `sudo sh scripts/disable-hidpi.sh --confirm`.

---

## 10. Migrasi Dual-Boot ke NVMe Internal Bersama Windows 11

*(Lewati langkah 10.1–10.3 jika sejak Langkah 5 kamu sudah langsung menginstal macOS di partisi NVMe internal — cukup lanjut ke Langkah 10.4 untuk memindahkan `EFI/OC` ke NVMe ESP!)*

> **ATURAN EMAS KEAMANAN DATA:**
> - **Backup dulu seluruh isi ESP Windows** (`EFI/Microsoft` dll.) ke zip sebelum menyentuh partisi NVMe!
> - Selalu pastikan **BitLocker OFF** di Windows sebelum shrink partisi `C:`.
> - **JANGAN PERNAH** menghapus atau menimpa folder `EFI/Microsoft`!

### 10.1 Shrink Partisi Windows & Siapkan Partisi APFS NVMe
1. Di Windows: buka **Disk Management** -> klik kanan `C:` -> **Shrink Volume** minimal `102400 MB` (100 GB) hingga `204800 MB` (200 GB). Biarkan ruang kosongnya *Unallocated* (atau format sementara NTFS kosong).
2. Boot kembali ke macOS (dari SSD Eksternal Staging) -> cek nomor partisi target dengan:
   ```sh
   diskutil list
   ```
   *(Pastikan ukuran byte & identifier partisi kosong tersebut 100% benar — JANGAN sampai salah pilih partisi Windows!)*
3. Format HANYA partisi target tersebut ke APFS (ganti `disk0sX` dengan partisi kosongmu):
   ```sh
   sudo diskutil eraseVolume APFS "macOS NVMe" /dev/disk0sX
   ```

### 10.2 Clone Sistem macOS Live ke NVMe (`asr`)
`asr` menyalin macOS beserta Sealed System Volume (`Sealed: Yes`) secara utuh dan cepat:
```sh
# Pastikan target volume sudah ter-mount di "/Volumes/macOS NVMe"
sudo asr restore --source / --target "/Volumes/macOS NVMe" --erase --noprompt
```
Setelah selesai, perbarui Preboot & bless volume NVMe:
```sh
diskutil apfs list  # Catat identifier volume NVMe baru (misal diskXs1)
sudo diskutil apfs updatePreboot /dev/diskXs1
sudo bless --mount "/Volumes/macOS NVMe" --setBoot
```

### 10.3 Uji Boot NVMe & Bersihkan Verbose Log
1. Reboot lewat OpenCore USB/Staging -> pilih **`macOS NVMe`** -> pastikan masuk desktop dan `diskutil apfs list` menunjukkan volume boot berada di `PCI-Express` NVMe dengan `Sealed: Yes`.
2. Hapus `-v` dan `debug=0x100` dari `boot-args` serta set `Misc -> Debug -> Target = 0` untuk boot logo Apple yang bersih.

### 10.4 Pasang `EFI/OC` ke NVMe ESP (Gaya A Dual-Boot)
1. Mount ESP NVMe internal (biasanya `disk0s1` — cek dulu dengan `diskutil list` dan pastikan ruang kosong minimal `60 MB`!):
   ```sh
   sudo diskutil mount /dev/disk0s1
   df -h /Volumes/EFI   # (atau /Volumes/"NO NAME" — cek nama mount di output mount!)
   ```
2. **BACKUP ESP Windows terlebih dahulu!**
   ```sh
   zip -r ~/Windows-ESP-backup.zip /Volumes/EFI/EFI
   ```
3. Salin **HANYA** folder `EFI/OC` milikmu ke ESP NVMe (biarkan `EFI/Microsoft` tetap utuh):
   ```sh
   cp -R /Volumes/USB_EFI/EFI/OC /Volumes/EFI/EFI/OC
   ```
4. Di `EFI/OC/config.plist` pada NVMe ESP, ubah:
   - `Misc -> Boot -> LauncherOption` = **`Full`**
   - `Misc -> Boot -> LauncherPath` = **`\EFI\OC\OpenCore.efi`**
   - `Misc -> Boot -> Timeout` = **`3`** (atau `5`)
5. Validasi dengan `plutil -lint` lalu unmount ESP NVMe.

### 10.5 Registrasi UEFI OpenCore untuk BIOS HP Victus / InsydeH2O
Banyak laptop consumer (terutama **HP Victus / Pavilion / Omen dengan BIOS InsydeH2O**) menyembunyikan `\EFI\OC\OpenCore.efi` jika belum didaftarkan di NVRAM firmware.
1. Cabut USB/SSD eksternal, boot ke **Windows 11**.
2. Buka **PowerShell as Administrator** lalu jalankan script aman bawaan repo:
   ```powershell
   Set-ExecutionPolicy Bypass -Scope Process -Force
   .\scripts\windows-register-opencore.ps1
   ```
   *(Script ini hanya men-clone entry `{bootmgr}` menjadi entry baru `OpenCore` — Windows Boot Manager asli tidak pernah diubah!)*
3. **Restart!** Menu OpenCore picker sekarang muncul otomatis setiap menyalakan laptop untuk memilih **macOS** atau **Windows 11**!

---

## 11. Dev Tools (MacPorts) & Verifikasi Akhir

### 11.1 Instal MacPorts (Pengganti Homebrew di x86_64 Sequoia)
Versi Homebrew modern tidak lagi mendukung macOS `x86_64`. Instal **MacPorts** resmi bertanda tangan Apple Developer dengan satu perintah:
```sh
sudo sh /path/ke/repo/scripts/install-macports.sh
```
Setelah selesai, buka Terminal baru lalu pasang paket CLI seperti biasa:
```sh
sudo port install git wget htop jq fastfetch
```

### 11.2 Audit Kesehatan Sistem Akhir
Jalankan script verifikasi read-only bawaan repo untuk memastikan semua komponen berjalan optimal:
```sh
sh /path/ke/repo/scripts/check-system.sh
```

Selamat! Laptop AMD Ryzen + NVIDIA RTX kamu sekarang menjalankan **macOS 15 Sequoia native** berdampingan dengan Windows 11 secara mulus. Jika menemui kendala di langkah mana pun, cek [TROUBLESHOOTING.md](TROUBLESHOOTING.md)!
