#!/bin/sh
# Controlla dimensione e MD5 degli MBN del POCO F4 nella cartella mbn/ (o in quella indicata).
# Uso: sh scripts/verifica_mbn.sh [cartella]
# Esce con codice 0 se tim_poco.mbn è corretto e h3g_poco.mbn, se presente, è corretto.

DIR=${1:-$(dirname "$0")/../mbn}
ERRORI=0

md5() {
  if command -v md5sum >/dev/null 2>&1; then md5sum "$1" | cut -d' ' -f1
  else md5 -q "$1"; fi
}

controlla() {
  NOME=$1; BYTE=$2; MD5=$3; OBBLIGATORIO=$4
  F=$DIR/$NOME
  if [ ! -f "$F" ]; then
    if [ "$OBBLIGATORIO" = si ]; then
      echo "ERRORE  $NOME: non trovato in $DIR"; ERRORI=1
    else
      echo "--      $NOME: non presente (serve solo per WindTre/Very)"
    fi
    return
  fi
  B=$(wc -c < "$F" | tr -d ' ')
  M=$(md5 "$F")
  if [ "$M" = "$MD5" ]; then
    echo "OK      $NOME: $B byte, MD5 $M"
  elif [ "$M" = "eabe44140240fb5b7a59741e23e0ef51" ]; then
    echo "ERRORE  $NOME: è l'MBN TIM originale del Mi 10T (senza VoWiFi), non quello del POCO F4"; ERRORI=1
  else
    echo "ERRORE  $NOME: $B byte, MD5 $M; atteso $BYTE byte, MD5 $MD5"; ERRORI=1
  fi
}

controlla tim_poco.mbn 51268 e7159c92c28fbf996bf5e5c9f9dfb060 si
controlla h3g_poco.mbn 53304 9db027b26f8ce1cf176b1368494b8050 no

[ $ERRORI -eq 0 ] && echo "Tutto a posto." || echo "Controlla di aver estratto i file dalla ROM EEA 1.0.9.0 del POCO F4."
exit $ERRORI
