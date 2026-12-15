#!/bin/sh
# Crea lo zip del modulo Magisk in dist/, con gli MBN presi da mbn/.
# Uso: sh scripts/crea_modulo.sh [completo|solo-tim]
#   completo  TIM + H3G Italia (WindTre/Very), come sul Mi 10T. È la scelta predefinita.
#   solo-tim  solo TIM, per lasciare intatto il profilo della SIM WindTre (come sul Mi 10 Pro).
# Serve zip oppure python3.

set -e
cd "$(dirname "$0")/.."
VARIANTE=${1:-completo}
case "$VARIANTE" in completo|solo-tim) ;; *) echo "Uso: $0 [completo|solo-tim]"; exit 2 ;; esac

if [ "$VARIANTE" = completo ] && [ ! -f mbn/h3g_poco.mbn ]; then
  echo "ERRORE  manca mbn/h3g_poco.mbn: mettilo in mbn/ oppure usa 'solo-tim'"; exit 1
fi
sh scripts/verifica_mbn.sh mbn

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/META-INF/com/google/android" dist
cp module/META-INF/com/google/android/update-binary module/META-INF/com/google/android/updater-script "$TMP/META-INF/com/google/android/"
cp mbn/tim_poco.mbn "$TMP/"

if [ "$VARIANTE" = completo ]; then
  cp module/module.prop module/post-fs-data.sh "$TMP/"
  cp mbn/h3g_poco.mbn "$TMP/"
  ZIP=dist/vowifi_mbn_tim_h3g.zip
else
  sed -e 's/^name=.*/name=VoWiFi MBN TIM/' \
      -e "s/^description=.*/description=All'avvio sostituisce l'MBN TIM Italia con quello del POCO F4, che contiene il VoWiFi. Log in \/data\/local\/tmp\/tim_mbn.log/" \
      module/module.prop > "$TMP/module.prop"
  grep -v '^sostituisci H3G/' module/post-fs-data.sh > "$TMP/post-fs-data.sh"
  ZIP=dist/vowifi_mbn_solo_tim.zip
fi

# Fine riga Unix, nel caso i file siano passati da Windows.
for f in module.prop post-fs-data.sh META-INF/com/google/android/update-binary META-INF/com/google/android/updater-script; do
  tr -d '\r' < "$TMP/$f" > "$TMP/$f.lf" && mv "$TMP/$f.lf" "$TMP/$f"
done

rm -f "$ZIP"
ASSOLUTO=$(pwd)/$ZIP
if command -v zip >/dev/null 2>&1; then
  (cd "$TMP" && zip -q -r -X "$ASSOLUTO" module.prop post-fs-data.sh ./*.mbn META-INF)
else
  python3 - "$TMP" "$ASSOLUTO" <<'EOF'
import os, sys, zipfile
src, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(src):
        for name in sorted(files):
            p = os.path.join(root, name)
            z.write(p, os.path.relpath(p, src).replace(os.sep, "/"))
EOF
fi
echo "Creato $ZIP"
echo "Copialo sul telefono e installalo da Magisk: Moduli > Installa da memoria."
