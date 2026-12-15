# Crea i due file EFS che servono alla SIM WindTre/Very con il profilo H3G Italia del POCO F4,
# che non li contiene. Da caricare con EFS Explorer > "Copy item file from PC".
# Uso, dalla cartella del repository:
#   powershell -ExecutionPolicy Bypass -File scripts\crea_file_efs.ps1 -Slot <1|2> [-Cartella <percorso>]
#   slot 1 -> nomi senza suffisso, slot 2 -> nomi con _Subscription01
#
#   wlan_offload_config  -> /nv/item_files/data/wlan_config/   contenuto 02
#   wifi_config          -> /nv/item_files/modem/mmode/        contenuto 00 01 01 05 00 00 00 00 00 00 00

param(
    [Parameter(Mandatory = $true)][ValidateSet('1', '2')][string]$Slot,
    [string]$Cartella
)
$ErrorActionPreference = 'Stop'

if (-not $Cartella) { $Cartella = Join-Path (Split-Path -Parent $PSScriptRoot) "dist\efs_slot$Slot" }
$Cartella = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Cartella)
$suf = if ($Slot -eq '2') { '_Subscription01' } else { '' }
New-Item -ItemType Directory -Force -Path $Cartella | Out-Null

$wlan = Join-Path $Cartella "wlan_offload_config$suf"
$wifi = Join-Path $Cartella "wifi_config$suf"
[IO.File]::WriteAllBytes($wlan, [byte[]](0x02))
[IO.File]::WriteAllBytes($wifi, [byte[]](0x00, 0x01, 0x01, 0x05, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00))

Write-Host "Creati in ${Cartella}:"
Write-Host "  wlan_offload_config$suf  ($((Get-Item -LiteralPath $wlan).Length) byte) -> /nv/item_files/data/wlan_config/"
Write-Host "  wifi_config$suf  ($((Get-Item -LiteralPath $wifi).Length) byte) -> /nv/item_files/modem/mmode/"
