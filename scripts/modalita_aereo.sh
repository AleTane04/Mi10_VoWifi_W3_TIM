#!/bin/sh
# Modifica una copia di overideconfig per permettere (2) o bloccare (1) il VoWiFi in modalità aereo.
# Il file originale non viene toccato: la copia va in dist/modalita_aereo/ con lo stesso nome,
# pronta da trascinare in /efsprofiles/ con EFS Explorer.
# Uso: sh scripts/modalita_aereo.sh <file overideconfig> [2|1]

FILE=$1
VAL=${2:-2}
[ -f "$FILE" ] || { echo "Uso: $0 <file overideconfig> [2|1]"; exit 2; }
case "$VAL" in 1|2) ;; *) echo "Il valore deve essere 2 (permette) o 1 (blocca)"; exit 2 ;; esac
OUT=$(dirname "$0")/../dist/modalita_aereo
mkdir -p "$OUT"
DEST=$OUT/$(basename "$FILE")

# Fine riga Unix, nel caso il file sia passato da un editor di Windows.
tr -d '\r' < "$FILE" > "$DEST"

if grep -q '^\*enableRegistrationInLPM *=' "$DEST"; then
  sed -i.bak "s/^\*enableRegistrationInLPM *=.*/*enableRegistrationInLPM = $VAL/" "$DEST" && rm -f "$DEST.bak"
  echo "Riga trovata: impostata a $VAL"
elif grep -q '^\[Registration:RegistrationSettings\]' "$DEST"; then
  awk -v v="$VAL" '{print} /^\[Registration:RegistrationSettings\]/ {print ""; print "*enableRegistrationInLPM = " v}' "$DEST" > "$DEST.tmp" && mv "$DEST.tmp" "$DEST"
  echo "Sezione trovata senza la riga: riga aggiunta con il valore $VAL (caso non ancora provato su un telefono)"
else
  [ -n "$(tail -c 1 "$DEST")" ] && printf '\n' >> "$DEST"
  printf '[Registration:RegistrationSettings]\n\n*enableRegistrationInLPM = %s\n\n' "$VAL" >> "$DEST"
  echo "Riga assente: aggiunta in fondo con il valore $VAL"
fi
echo "Creato $DEST"
grep -n 'enableRegistrationInLPM *=' "$DEST"
