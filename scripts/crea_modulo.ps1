# Crea lo zip del modulo Magisk in dist\, con gli MBN presi da mbn\.
# Uso, dalla cartella del repository:
#   powershell -ExecutionPolicy Bypass -File scripts\crea_modulo.ps1 [-Variante completo|solo-tim]
#   completo  TIM + H3G Italia (WindTre/Very), come sul Mi 10T. E' la scelta predefinita.
#   solo-tim  solo TIM, per lasciare intatto il profilo della SIM WindTre (come sul Mi 10 Pro).
# Lo zip viene scritto con i percorsi in formato Unix (META-INF/...) e i file di testo con fine
# riga LF: Compress-Archive di Windows non va bene per i moduli Magisk.

param([ValidateSet('completo', 'solo-tim')][string]$Variante = 'completo')
$ErrorActionPreference = 'Stop'

$radice = Split-Path -Parent $PSScriptRoot
$mbn = Join-Path $radice 'mbn'
$mod = Join-Path $radice 'module'
$dist = Join-Path $radice 'dist'
$android = Join-Path $mod 'META-INF\com\google\android'

if ($Variante -eq 'completo' -and -not (Test-Path -LiteralPath (Join-Path $mbn 'h3g_poco.mbn'))) {
    Write-Host "ERRORE  manca mbn\h3g_poco.mbn: mettilo in mbn\ oppure usa -Variante solo-tim" -ForegroundColor Red
    exit 1
}
& (Join-Path $PSScriptRoot 'verifica_mbn.ps1') -Cartella $mbn
if ($LASTEXITCODE -ne 0) { exit 1 }

function Leggi-TestoLF([string]$percorso) {
    $t = [IO.File]::ReadAllText($percorso)
    $t = $t -replace "`r`n", "`n"
    $t = $t -replace "`r", "`n"
    return $t
}

function Aggiungi-Testo($zip, [string]$voce, [string]$testo) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $w = New-Object System.IO.StreamWriter(($zip.CreateEntry($voce)).Open(), $utf8)
    $w.Write($testo)
    $w.Dispose()
}

function Aggiungi-File($zip, [string]$voce, [string]$percorso) {
    $b = [IO.File]::ReadAllBytes($percorso)
    $s = ($zip.CreateEntry($voce)).Open()
    $s.Write($b, 0, $b.Length)
    $s.Dispose()
}

$prop = Leggi-TestoLF (Join-Path $mod 'module.prop')
$sh = Leggi-TestoLF (Join-Path $mod 'post-fs-data.sh')
if ($Variante -eq 'solo-tim') {
    $prop = $prop -replace '(?m)^name=.*$', 'name=VoWiFi MBN TIM'
    $prop = $prop -replace '(?m)^description=.*$', "description=All'avvio sostituisce l'MBN TIM Italia con quello del POCO F4, che contiene il VoWiFi. Log in /data/local/tmp/tim_mbn.log"
    $sh = (($sh -split "`n") | Where-Object { $_ -notmatch '^sostituisci H3G/' }) -join "`n"
    $nome = 'vowifi_mbn_solo_tim.zip'
} else {
    $nome = 'vowifi_mbn_tim_h3g.zip'
}

Add-Type -AssemblyName System.IO.Compression
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$zipPath = Join-Path $dist $nome
$fs = [IO.File]::Open($zipPath, [IO.FileMode]::Create)
$zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    Aggiungi-Testo $zip 'module.prop' $prop
    Aggiungi-Testo $zip 'post-fs-data.sh' $sh
    Aggiungi-File $zip 'tim_poco.mbn' (Join-Path $mbn 'tim_poco.mbn')
    if ($Variante -eq 'completo') {
        Aggiungi-File $zip 'h3g_poco.mbn' (Join-Path $mbn 'h3g_poco.mbn')
    }
    Aggiungi-Testo $zip 'META-INF/com/google/android/update-binary' (Leggi-TestoLF (Join-Path $android 'update-binary'))
    Aggiungi-Testo $zip 'META-INF/com/google/android/updater-script' (Leggi-TestoLF (Join-Path $android 'updater-script'))
} finally {
    $zip.Dispose()
    $fs.Dispose()
}

Write-Host "Creato dist\$nome"
Write-Host 'Copialo sul telefono e installalo da Magisk: Moduli > Installa da memoria.'
