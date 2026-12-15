# Controlla dimensione e MD5 degli MBN del POCO F4 nella cartella mbn\ (o in quella indicata).
# Uso, dalla cartella del repository:
#   powershell -ExecutionPolicy Bypass -File scripts\verifica_mbn.ps1 [-Cartella <percorso>]
# Esce con codice 0 se tim_poco.mbn e' corretto e h3g_poco.mbn, se presente, e' corretto.

param([string]$Cartella = (Join-Path (Split-Path -Parent $PSScriptRoot) 'mbn'))

$MD5_STOCK_MI10T = 'eabe44140240fb5b7a59741e23e0ef51'
$attesi = @(
    @{ Nome = 'tim_poco.mbn'; Byte = 51268; Md5 = 'e7159c92c28fbf996bf5e5c9f9dfb060'; Obbligatorio = $true },
    @{ Nome = 'h3g_poco.mbn'; Byte = 53304; Md5 = '9db027b26f8ce1cf176b1368494b8050'; Obbligatorio = $false }
)

$errori = 0
foreach ($a in $attesi) {
    $f = Join-Path $Cartella $a.Nome
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) {
        if ($a.Obbligatorio) {
            Write-Host "ERRORE  $($a.Nome): non trovato in $Cartella" -ForegroundColor Red
            $errori++
        } else {
            Write-Host "--      $($a.Nome): non presente (serve solo per WindTre/Very)"
        }
        continue
    }
    $byte = (Get-Item -LiteralPath $f).Length
    $md5 = (Get-FileHash -LiteralPath $f -Algorithm MD5).Hash.ToLower()
    if ($md5 -eq $a.Md5) {
        Write-Host "OK      $($a.Nome): $byte byte, MD5 $md5" -ForegroundColor Green
    } elseif ($md5 -eq $MD5_STOCK_MI10T) {
        Write-Host "ERRORE  $($a.Nome): è l'MBN TIM originale del Mi 10T (senza VoWiFi), non quello del POCO F4" -ForegroundColor Red
        $errori++
    } else {
        Write-Host "ERRORE  $($a.Nome): $byte byte, MD5 $md5; atteso $($a.Byte) byte, MD5 $($a.Md5)" -ForegroundColor Red
        $errori++
    }
}

if ($errori -eq 0) {
    Write-Host 'Tutto a posto.'
} else {
    Write-Host 'Controlla di aver estratto i file dalla ROM EEA 1.0.9.0 del POCO F4.'
}
exit $errori
