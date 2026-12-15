#!/bin/sh
# Crea i due file EFS che servono alla SIM WindTre/Very con il profilo H3G Italia del POCO F4,
# che non li contiene. Da caricare con EFS Explorer > "Copy item file from PC".
# Uso: sh scripts/crea_file_efs.sh <slot> [cartella]
#   slot 1 -> nomi senza suffisso, slot 2 -> nomi con _Subscription01
#
#   wlan_offload_config  -> /nv/item_files/data/wlan_config/   contenuto 02
#   wifi_config          -> /nv/item_files/modem/mmode/        contenuto 00 01 01 05 00 00 00 00 00 00 00

SLOT=$1
case "$SLOT" in
  1) SUF="" ;;
  2) SUF="_Subscription01" ;;
  *) echo "Uso: $0 <1|2> [cartella]"; exit 2 ;;
esac
OUT=${2:-$(dirname "$0")/../dist/efs_slot$SLOT}
mkdir -p "$OUT"

printf '\002' > "$OUT/wlan_offload_config$SUF"
printf '\000\001\001\005\000\000\000\000\000\000\000' > "$OUT/wifi_config$SUF"

echo "Creati in $OUT:"
echo "  wlan_offload_config$SUF  ($(wc -c < "$OUT/wlan_offload_config$SUF" | tr -d ' ') byte) -> /nv/item_files/data/wlan_config/"
echo "  wifi_config$SUF  ($(wc -c < "$OUT/wifi_config$SUF" | tr -d ' ') byte) -> /nv/item_files/modem/mmode/"
