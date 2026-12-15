# Modifica una copia di overideconfig per permettere (2) o bloccare (1) il VoWiFi in modalita' aereo.
# Il file originale non viene toccato: la copia va in dist\modalita_aereo\ con lo stesso nome,
# pronta da trascinare in /efsprofiles/ con EFS Explorer.
# Uso, dalla cartella del repository:
#   powershell -ExecutionPolicy Bypass -File scripts\modalita_aereo.ps1 -Percorso <overideconfig> [-Valore 2|1]

param(
    [Parameter(Mandatory = $true)][string]$Percorso,
    [ValidateSet('1', '2')][string]$Valore = '2'
)
$ErrorActionPreference = 'Stop'

$in = (Resolve-Path -LiteralPath $Percorso).Path
$out = Join-Path (Split-Path -Parent $PSScriptRoot) 'dist\modalita_aereo'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$dest = Join-Path $out (Split-Path -Leaf $in)

# Latin-1 lascia ogni byte com'e'; la fine riga diventa LF.
$latin1 = [Text.Encoding]::GetEncoding(28591)
$t = ([IO.File]::ReadAllText($in, $latin1) -replace "`r`n", "`n")
$riga = "*enableRegistrationInLPM = $Valore"

if ($t -cmatch '(?m)^\*enableRegistrationInLPM *=') {
    $t = ([regex]'(?m)^\*enableRegistrationInLPM *=[^\n]*').Replace($t, $riga)
    Write-Host "Riga trovata: impostata a $Valore"
} elseif ($t -cmatch '(?m)^\[Registration:RegistrationSettings\]') {
    $t = ([regex]'(?m)^(\[Registration:RegistrationSettings\])[^\n]*\n?').Replace($t, "`$1`n`n$riga`n", 1)
    Write-Host "Sezione trovata senza la riga: riga aggiunta con il valore $Valore (caso non ancora provato su un telefono)"
} else {
    if ($t.Length -gt 0 -and -not $t.EndsWith("`n")) { $t += "`n" }
    $t += "[Registration:RegistrationSettings]`n`n$riga`n`n"
    Write-Host "Riga assente: aggiunta in fondo con il valore $Valore"
}

[IO.File]::WriteAllText($dest, $t, $latin1)
Write-Host "Creato $dest"
