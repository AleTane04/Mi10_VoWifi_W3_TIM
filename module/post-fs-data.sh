#!/system/bin/sh
# Copre (bind mount) gli MBN del firmware con quelli del POCO F4, prima che Android
# copi gli MBN in /data/vendor/modem_config e li carichi nel modem. Il firmware non viene modificato.
MODDIR=${0%/*}
BASE=/vendor/firmware_mnt/image/modem_pr/mcfg/configs/mcfg_sw/generic/EU
LOG=/data/local/tmp/tim_mbn.log
sostituisci() {
  ORIG=$BASE/$1/mcfg_sw.mbn
  NEW=$MODDIR/$2
  [ -f "$ORIG" ] && [ -f "$NEW" ] || { echo "$(date) $1: file mancante" >> "$LOG"; return; }
  CTX=$(ls -Z "$ORIG" | awk '{print $1}')
  chmod 444 "$NEW"
  chcon "$CTX" "$NEW"
  mount -o bind "$NEW" "$ORIG"
  RES=$?
  echo "$(date) $1: contesto=$CTX mount=$RES dimensione=$(stat -c %s "$ORIG")" >> "$LOG"
}
sostituisci TIM/Commercial/Italy tim_poco.mbn
sostituisci H3G/Commercial/Italy h3g_poco.mbn
chmod 644 "$LOG"
