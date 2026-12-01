<#
.SYNOPSIS
    Safely register OpenCore (\EFI\OC\OpenCore.efi) as the first UEFI boot entry in Windows.

.DESCRIPTION
    Many consumer laptop UEFI firmwares (especially HP InsydeH2O on HP Victus / Pavilion / Omen)
    do NOT automatically show \EFI\OC\OpenCore.efi in the F9 boot menu when OpenCore shares the
    internal NVMe EFI System Partition with Windows 11.

    This script safely COPIES the existing Windows Boot Manager entry ('{bootmgr}') to create a
    brand-new NVRAM entry named "OpenCore" pointing to \EFI\OC\OpenCore.efi and places it first
    in the UEFI firmware boot order. Your original Windows Boot Manager is NEVER modified or deleted.

.NOTES
    Run in PowerShell as Administrator AFTER copying EFI\OC onto your internal NVMe EFI partition.
#>

#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'

Write-Host "=== 1) Checking Existing UEFI Firmware Entries ===" -ForegroundColor Cyan
bcdedit /enum firmware | Select-String -Pattern "identifier|description|path"

Write-Host "`n=== 2) Creating New 'OpenCore' UEFI Entry (Cloning {bootmgr} Safely) ===" -ForegroundColor Cyan
$copyOut = bcdedit /copy '{bootmgr}' /d 'OpenCore'
Write-Host $copyOut

if ($copyOut -match '(\{[0-9a-fA-F\-]+\})') {
    $ocId = $Matches[1]
} else {
    throw "Could not parse new entry GUID from bcdedit output!"
}

Write-Host "New OpenCore UEFI GUID: $ocId" -ForegroundColor Green

Write-Host "`n=== 3) Pointing $ocId to \EFI\OC\OpenCore.efi ===" -ForegroundColor Cyan
bcdedit /set $ocId path '\EFI\OC\OpenCore.efi'

Write-Host "`n=== 4) Setting OpenCore First in Firmware Boot Order ===" -ForegroundColor Cyan
bcdedit /set '{fwbootmgr}' displayorder $ocId /addfirst

Write-Host "`n=== 5) Verification (Firmware Boot Order) ===" -ForegroundColor Cyan
bcdedit /enum '{fwbootmgr}'
bcdedit /enum $ocId

Write-Host "`nDONE! Reboot your laptop — OpenCore boot picker should now appear natively." -ForegroundColor Green
Write-Host "If anything ever goes wrong, press F9 (HP) / F12 at boot and select 'OS Boot Manager' (Windows) directly." -ForegroundColor Yellow
