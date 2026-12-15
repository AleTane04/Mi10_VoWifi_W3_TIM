# Mi 10T Pro: VoWiFi (TIM, WindTre/Very) e 5G – guida definitiva

Aggiornata al 13/12/2026. Per il perché di ogni passo vedi [Basi tecniche](basi-tecniche.md); gli script in [`scripts/`](../scripts) fanno in automatico i passi 4, 5 e 7 e la modifica per la modalità aereo.

Questa guida raccoglie il lavoro fatto tra il 23 novembre e l'8 dicembre 2026 su un Mi 10T con ROM ufficiale MIUI 14: cosa funziona, cosa è stato modificato e perché, e come rifare tutto da zero. Le parti segnate come "verificato" sono state provate su questo telefono; le altre sono indicate come prove da fare.

## Stato finale (verificato il 24/11/2026)

| Funzione | SIM TIM (slot 1, SIM dati) | SIM Very (slot 2) |
| --- | --- | --- |
| VoLTE | Sì | Sì |
| VoWiFi | Sì, con l'MBN TIM del POCO F4 | Sì, con l'MBN H3G Italia del POCO F4 più due file EFS |
| 5G NSA | Sì | Solo se diventa SIM dati |
| 5G SA | No: il modem entra in modalità SA ma non trova celle; il Mi 10T Pro probabilmente non dichiara bande SA | No |

Con questa configurazione `adb shell getprop | findstr /i mbn` deve mostrare:

```
[persist.radio.mbn_sw_sub0]: [NV#71546=7;TIM_Italy_Commercial(0x0A012B04)]
[persist.radio.mbn_sw_sub1]: [NV#71546=7;H3G_Italy_Commercial(0x0A012A0B)]
[persist.radio.modem_sw_mbn_count]: [104]
```

**Le modifiche attive**

| # | Cosa | Dove | Valore | Come si annulla |
| --- | --- | --- | --- | --- |
| 1 | Controllo operatore MIUI | Dialer | `*#*#86583#*#*` (VoLTE) e `*#*#869434#*#*` (VoWiFi) su "disabled" | Ricomporre i codici finché dicono "enabled" |
| 2 | Override VoWiFi di Android | Proprietà `persist.dbg.wfc_avail_ovr` | `1` | `setprop persist.dbg.wfc_avail_ovr 0` |
| 3 | Modulo Magisk "VoWiFi MBN TIM + WindTre" (v2) | `/data/adb/modules/tim_vowifi_mbn` | A ogni avvio sostituisce gli MBN TIM e H3G Italia del firmware con quelli del POCO F4 | Rimuoverlo dall'app Magisk |
| 4 | Percorso della lista MBN | Proprietà `persist.radio.sw_mbn_txt_path` | `.../mcfg_sw//mbn_eea.txt` oppure `.../mcfg_sw/./mbn_eea.txt` | `resetprop -p --delete persist.radio.sw_mbn_txt_path` |
| 5 | Wi-Fi per la SIM WindTre/Very nello slot 2 | EFS: `/nv/item_files/data/wlan_config/wlan_offload_config_Subscription01` e `/nv/item_files/modem/mmode/wifi_config_Subscription01` | `02` e `00 01 01 05 00 00 00 00 00 00 00` | Cancellare i due file con EFS Explorer |
| 6 | 5G SA e NSA attivi | EFS: `/nv/item_files/modem/mmode/nr5g_disable_mode` | `00` | Ricaricare il file originale salvato nel backup |

## Il telefono

- Xiaomi Mi 10T Pro (apollo, M2007J3SG) con ROM MIUI 14 EEA `V14.0.1.0.SJDEUXM`. Il Mi 10T (M2007J3SY) usa lo stesso firmware e lo stesso modem del Mi 10T Pro e dovrebbe comportarsi allo stesso modo, ma non è stato provato. In questa guida "Mi 10T" indica il telefono provato.
- Snapdragon 865 con modem esterno Snapdragon X55. Firmware del modem `MPSS.HI.2.5.c1-00029-SDX55`.
- MIUI 14 su Android 12, build `user`, bootloader sbloccato e root con Magisk.
- Gli MBN (i profili degli operatori) stanno in `/vendor/firmware_mnt/image/modem_pr/mcfg/configs/mcfg_sw`: 266 file. Il telefono ne carica nel modem 104, quelli elencati in `mbn_eea.txt`.
- MBN italiani del firmware originale: `TIM_Italy_Commercial` (`0x0A012B09`, 43.376 byte, senza VoWiFi), `H3G_Italy_Commercial` (`0x0A012A11`), `Italy-VoLTE-Vodafone` (`0x0A01047F`). Non ci sono profili per Iliad e Fastweb.

## Operatori italiani (novembre 2026)

| Operatore | VoWiFi | 5G SA per i privati | Sul Mi 10T |
| --- | --- | --- | --- |
| [TIM](https://www.tim.it/fisso-e-mobile/servizi/voce-wifi) | Sì dal 12/12/2022; solo in Italia e non in modalità aereo | [Prova "TIM 5G+"](https://tlcworld.it/tim-5g-plus-5g-stand-alone-roma-trial-motorola-prova-nsg/) a Roma, su invito | VoWiFi funzionante (questa guida). TIM non elenca il Mi 10T tra i telefoni compatibili, ma non lo blocca |
| [WindTre e Very](https://www.mondomobileweb.it/?p=251949) | Sì dal 2/12/2022, su qualsiasi Wi-Fi da fine settembre 2023 | [Rete SA dal gennaio 2026](https://www.ericsson.com/en/press-releases/3/2026/wind-tre-and-ericsson-switch-on-first-5g-standalone-network-in-italy), per aziende ed eventi | VoWiFi funzionante con Very (questa guida) |
| [Vodafone](https://www.mondomobileweb.it/?p=314549) | Sì dal 4/2/2026; ufficialmente solo alcuni Samsung, Google e, da fine marzo 2026, Apple | Nessun servizio annunciato | Non provato: vedi la sezione Vodafone |
| [Iliad](https://www.smartworld.it/news/wi-fi-calling-iliad-iniziati-test-italia.html) | In prova dal 19/10/2026 su poche SIM | Usato per alcuni eventi | Nessun MBN Iliad nel firmware |
| [Fastweb Mobile](https://www.fastweb.it/adsl-fibra-ottica/landing/mobile_res) | Sì | Nessun servizio annunciato | Nessun MBN Fastweb nel firmware |
| Kena, ho., PosteMobile, CoopVoce | Non annunciato | No | Niente da sbloccare |

## Come funziona

Per avere il VoWiFi servono tre livelli, e se uno dice no la funzione non c'è.

- **Rete**: la SIM deve avere VoLTE e VoWiFi abilitati dall'operatore.
- **Modem**: l'MBN attivo sulla SIM deve contenere la configurazione del VoWiFi: `iwlan_s2b_config.xml` (come collegarsi all'ePDG, il server VoWiFi dell'operatore), `wlan_offload_config` e `mmode/wifi_config`.
- **Android/MIUI**: deve mostrare l'interruttore "Effettua chiamate tramite WLAN". Sul Mi 10T la configurazione di Android (`carrier_wfc_ims_available_bool`) dice "no" per tutti gli operatori, quindi servono i codici MIUI e l'override.

**Come Xiaomi carica gli MBN.** Sul Mi 10T il Load di PDC non funziona, nemmeno con un MBN originale: PDC serve solo per vedere i profili, attivarli (Activate) e toglierli (Remove). I profili li carica il servizio radio di Xiaomi (`xiaomi_qcril_mbn`). A ogni avvio Android copia gli MBN del firmware in `/data/vendor/modem_config`; dopo circa 60 secondi il servizio confronta il percorso della lista (`mbn_eea.txt`) con quello salvato nel modem (`/nv/item_files/mcfg/rfs_cust_params`). Se sono uguali non ricarica niente e nel registro scrive:

```
xiaomi_qcril_sw_mbn_check: The matched txt path is same with modem's, will not update it.
==== SW MBN will not update ====
```

Se sono diversi, ricarica tutti i profili della lista. Il servizio legge anche la proprietà `persist.radio.sw_mbn_txt_path`: impostandola sullo stesso file scritto in modo diverso (con `//` o `/./`) si forza un ricaricamento. È su questo che si basa la procedura.

**Perché l'MBN del POCO F4.** Il POCO F4 (Snapdragon 870) ha lo stesso modem X55 ed è stato aggiornato fino al 2026. Nel suo firmware EEA 1.0.9.0:

- `TIM_Italy_Commercial` (`0x0A012B04`) contiene `iwlan_s2b_config.xml`, `wlan_offload_config`, `wifi_config` e i file ANDSF. L'indirizzo dell'ePDG viene ricavato dalla SIM (`epdg.epc.mnc001.mcc222.pub.3gppnetwork.org`), con i parametri IKEv2 di TIM. Invia al server l'identità del telefono e non registra il VoWiFi in modalità aereo (`enableRegistrationInLPM`), come dichiara anche TIM.
- `H3G_Italy_Commercial` (`0x0A012A0B`) contiene `iwlan_s2b_config.xml` ma **non** `wlan_offload_config` né `mmode/wifi_config`. Senza questi due il modem non attiva mai il Wi-Fi per quella SIM: nel registro la SIM resta su `transportType=WLAN registrationState=NOT_REG_OR_SEARCHING`. Per questo si aggiungono a mano due file EFS.
- `Italy-VoLTE-Vodafone` non contiene niente per il VoWiFi.

Il numero di versione degli MBN del POCO è più basso di quello degli originali (`2B04` contro `2B09`), ma non conta: il servizio Xiaomi ricarica in base al percorso della lista, non alla versione.

**Formato degli MBN.** Ogni impostazione dentro un MBN è un file EFS con un percorso e un contenuto. Il primo byte del contenuto (`07`) è un'intestazione del profilo e non finisce nel file: per esempio `wlan_offload_config` nel profilo vale `07 02`, ma sul telefono il file contiene solo `02`. Va tenuto presente se si ricopiano a mano valori presi da un MBN.

## Procedura completa da zero

**Cosa serve**

- Bootloader sbloccato e root con Magisk.
- PC Windows con QPST (QPST Configuration, EFS Explorer, PDC, Software Download), driver Qualcomm, platform-tools (adb), 7-Zip e un editor esadecimale (HxD).
- Circa 6 GB di spazio per scaricare la ROM del POCO F4.

**Passo 1 – Porta diagnostica**

```
adb shell su -c "setprop sys.usb.config diag,diag_mdm,qdss,qdss_mdm,serial_cdev,dpl,rmnet,adb"
```

In QPST Configuration → Ports usa la porta che mostra SDX55. La configurazione USB si perde a ogni riavvio: va ripetuta.

**Passo 2 – Backup**

- QCN: QPST Configuration → Start Clients → Software Download → scheda Backup → porta SDX55 → Start (SPC `000000`).
- File EFS: con EFS Explorer trascina sul PC i singoli file di `/policyman`, `/nv/item_files/modem/mmode`, `/nv/item_files/mcfg` e `/nv/item_files/ims`.
- MBN originali, per poterli confrontare:

    ```
    adb shell su -c "cp /vendor/firmware_mnt/image/modem_pr/mcfg/configs/mcfg_sw/generic/EU/TIM/Commercial/Italy/mcfg_sw.mbn /sdcard/tim_it.mbn"
    adb pull /sdcard/tim_it.mbn
    ```

Incolla i comandi una riga alla volta. Su Windows `findstr` cerca solo la prima parola: `findstr /i mbn` funziona, `findstr /i mbn mbn_sw_sub0` no.

**Passo 3 – Lato Android**

1. Dal dialer componi `*#*#86583#*#*` e `*#*#869434#*#*`, ognuno finché il messaggio dice "carrier check disabled".
2. Forza la disponibilità del VoWiFi:

    ```
    adb shell su -c "setprop persist.dbg.wfc_avail_ovr 1"
    ```

**Passo 4 – Prendere gli MBN dal POCO F4**

1. Da [MIUIrom](https://miuirom.org/phones/poco-f4) scarica la **Fastboot ROM EEA 1.0.9.0.ULMEUXM** del POCO F4 (5,89 GB). Non va installata: serve solo per estrarre due file.
2. Apri il `.tgz` con 7-Zip ed estrai `images/modem.img`.
3. Apri `modem.img` con 7-Zip (tasto destro → 7-Zip → Apri archivio) e vai in `image\modem_pr\mcfg\configs\mcfg_sw\generic\EU`.
4. Estrai i due file e rinominali:

| File nel firmware | Nuovo nome | Dimensione | MD5 |
| --- | --- | --- | --- |
| `TIM\Commercial\Italy\mcfg_sw.mbn` | `tim_poco.mbn` | 51.268 byte | `e7159c92c28fbf996bf5e5c9f9dfb060` |
| `H3G\Commercial\Italy\mcfg_sw.mbn` | `h3g_poco.mbn` | 53.304 byte | `9db027b26f8ce1cf176b1368494b8050` |

Per controllare l'MD5 su Windows: `certutil -hashfile tim_poco.mbn MD5`.

**Passo 5 – Modulo Magisk**

Copiare file in `/data/adb` da riga di comando su questo telefono non funziona ("Permission denied" anche da root), per questo si usa un modulo installato dall'app Magisk. Il modulo è uno zip con questa struttura:

```
module.prop
post-fs-data.sh
tim_poco.mbn
h3g_poco.mbn
META-INF/com/google/android/update-binary
META-INF/com/google/android/updater-script
```

`module.prop`:

```
id=tim_vowifi_mbn
name=VoWiFi MBN TIM + WindTre (Mi 10T)
version=v2
versionCode=2
author=AleTane04
description=All'avvio sostituisce gli MBN TIM Italia e H3G Italia (WindTre/Very) con quelli del POCO F4, che contengono il VoWiFi. Log in /data/local/tmp/tim_mbn.log
```

`post-fs-data.sh` (fine riga Unix, LF):

```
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
```

`META-INF/com/google/android/update-binary` (l'installatore standard dei moduli Magisk):

```
#!/sbin/sh
umask 022
OUTFD=$2
ZIPFILE=$3
ui_print() { echo "$1"; }
require_new_magisk() {
  ui_print "*******************************"
  ui_print " Serve Magisk v20.4 o successivo"
  ui_print "*******************************"
  exit 1
}
mount /data 2>/dev/null
[ -f /data/adb/magisk/util_functions.sh ] || require_new_magisk
. /data/adb/magisk/util_functions.sh
[ $MAGISK_VER_CODE -lt 20400 ] && require_new_magisk
install_module
exit 0
```

`META-INF/com/google/android/updater-script` contiene solo la riga `#MAGISK`.

Comprimi i file in uno zip, con `module.prop` alla radice e non dentro una cartella. Copialo sul telefono (`adb push vowifi_mbn_v2.zip /sdcard/Download/`), poi app Magisk → Moduli → Installa da memoria → Riavvia.

Se serve solo TIM, basta togliere `h3g_poco.mbn` e la riga `sostituisci H3G/...`.

**Passo 6 – Forzare il ricaricamento dei profili**

1. Imposta un percorso della lista che il modem non ha ancora visto. Usa `//` la prima volta e `/./` la seconda; per i ricaricamenti successivi va bene qualunque variante nuova (per esempio `/.//`):

    ```
    adb shell su -c "setprop persist.radio.sw_mbn_txt_path /readonly/firmware/image/modem_pr/mcfg/configs/mcfg_sw//mbn_eea.txt"
    ```

2. Riavvia e aspetta **5 minuti** senza toccare niente.
3. Controlla:

    ```
    adb shell su -c "cat /data/local/tmp/tim_mbn.log"
    adb shell getprop | findstr /i mbn
    ```

    Il log deve riportare `mount=0` e le dimensioni 51268 (TIM) e 53304 (H3G); `getprop` deve mostrare i profili del POCO e `modem_sw_mbn_count` 104. La data del 1970 nel log è normale.

4. Se una SIM non ha preso il profilo giusto, in PDC selezionalo → Activate → Sub giusta. Activate in PDC funziona.

**Passo 7 – SIM WindTre/Very: i due file EFS**

Servono perché l'H3G Italia del POCO non li contiene. Per la SIM nello slot 2 i nomi hanno il suffisso `_Subscription01`; per lo slot 1 si usano gli stessi nomi senza suffisso.

| File | Cartella EFS | Contenuto (esadecimale) | Byte |
| --- | --- | --- | --- |
| `wlan_offload_config_Subscription01` | `/nv/item_files/data/wlan_config/` | `02` | 1 |
| `wifi_config_Subscription01` | `/nv/item_files/modem/mmode/` | `00 01 01 05 00 00 00 00 00 00 00` | 11 |

I valori sono quelli del profilo TIM del POCO (e dell'H3G Danimarca), senza il byte di intestazione `07`.

1. Crea i file con HxD: File → Nuovo, scrivi i byte nell'area esadecimale, salva con il nome esatto e senza estensione.
2. In EFS Explorer, sulla porta SDX55, apri la cartella → tasto destro in uno spazio vuoto → **Copy item file from PC** → scegli il file.
3. Riavvia, attiva "Effettua chiamate tramite WLAN" sulla SIM e prova.

Per controllo, il `wlan_offload_config` senza suffisso della SIM TIM nello slot 1 contiene `02`.

**Passo 8 – 5G**

In EFS Explorer, `/nv/item_files/modem/mmode/nr5g_disable_mode` deve valere `00` (0 = SA e NSA attivi, 1 = SA spento, 2 = NSA spento). Si modifica scaricandolo, cambiandolo con HxD e ricaricandolo con **Copy item file from PC**. Per lo slot 2 il file è `nr5g_disable_mode_Subscription01`: serve solo se la SIM nello slot 2 è quella dati. Nessun MBN, originale o del POCO, riscrive questo file.

**Passo 9 – Prove**

- **VoLTE, per ogni SIM**: chiamata e SMS in 4G, in uscita e in entrata.
- **VoWiFi TIM**: non in modalità aereo. Resta sul Wi-Fi e in `*#*#4636#*#*` → Imposta tipo di rete preferito scegli **GSM only**; dopo 1–2 minuti View IMS Service Status deve indicare il Wi-Fi. Finito il test, rimetti il tipo di rete di prima.
- **VoWiFi Very/WindTre**: come per TIM. In modalità aereo funziona solo dopo la modifica della sezione successiva.
- Durante una chiamata sul Wi-Fi compare l'icona del Wi-Fi.

## VoWiFi in modalità aereo (verificato l'08/12/2026)

I profili italiani non registrano il VoWiFi in modalità aereo (LPM). L'impostazione sta in un file di testo che ogni MBN scrive nel modem, `/efsprofiles/overideconfig` per lo slot 1 e `/efsprofiles/overideconfig_Subscription01` per lo slot 2:

```
[Registration:RegistrationSettings]
*enableRegistrationInLPM = 1
```

`1` blocca la registrazione sul Wi-Fi in modalità aereo, `2` la permette. Il profilo TIM del POCO ha la riga con `1`; l'H3G Italia non ce l'ha e il valore predefinito del modem la blocca.

1. In EFS Explorer trascina sul PC i due file da `/efsprofiles/` e tienine una copia intatta.
2. Con Notepad++ (fine riga Unix, nessuna estensione): dove c'è `*enableRegistrationInLPM = 1` metti `2`; dove la riga manca aggiungi in fondo `[Registration:RegistrationSettings]` e, sotto, `*enableRegistrationInLPM = 2`.
3. Trascina i file modificati di nuovo in `/efsprofiles/` e conferma la sovrascrittura. Sono file normali, non item file: "Copy item file from PC" non serve.
4. Riavvia e prova: modalità aereo, solo Wi-Fi acceso, 2 minuti di attesa, poi View IMS Service Status.

La modifica resta finché il modem non riattiva il profilo: succede cambiando SIM nello slot o con un ricaricamento della lista (passo 6). In quel caso basta ricaricare i due file modificati. Se un giorno sparisse anche a un semplice riavvio, le strade sono due: mettere a `00` `/nv/item_files/mcfg/mcfg_autoselect_by_uim` (ferma la scelta automatica del profilo in base alla SIM) oppure inserire il valore `2` direttamente negli MBN del modulo. Con la modalità aereo e il VoWiFi attivi, il 112 non deve contare sul Wi-Fi: è il motivo per cui gli operatori italiani tengono spenta questa funzione.

## Altri telefoni: Mi 10 Pro (verificato l'08/12/2026)

La stessa procedura ha funzionato su un Mi 10 Pro cinese (`M2001J1C`) con ROM xiaomi.eu 14.0.4.0.TJACNXM, Android 13, firmware del modem `2.5.c1-50.1a`. Il suo MBN TIM ha la stessa versione `0x0A012B09` del Mi 10T, quindi senza VoWiFi.

- Sul telefono c'è lo strumento MBN di Xiaomi (`*#*#663368378#*#*`, "MBN config loading and activing tool"): mostra i profili attivi per SUB0 e SUB1 e permette di attivarli senza PC (Act). Il pulsante update ricarica tutti i profili nel modem: durante il ricaricamento l'app può risultare bloccata per alcuni minuti, e va lasciata finire.
- Si usa il modulo solo TIM (`tim_poco.mbn` e la sola riga `sostituisci TIM/...`), così il profilo WindTre che funziona non viene toccato. Dopo il riavvio, nello strumento: `EU/TIM/Commercial/Italy` → SUB della SIM TIM → Act, e se la versione resta `2B09`, update e poi di nuovo Act. Deve comparire `TIM_Italy_Commercial(0x0A012B04)`.
- I file `overideconfig` vanno presi dal telefono stesso: dipendono dal profilo attivo su ciascuno slot e non si copiano da un telefono all'altro.

## Cosa sopravvive

| Situazione | Cosa succede |
| --- | --- |
| Riavvio | Resta tutto: i profili sono nel modem e il servizio non ricarica finché il percorso non cambia; se ricaricasse, il modulo gli fa prendere di nuovo quelli del POCO |
| SIM spostata di slot o cambiata | Il modem sceglie il profilo in base alla SIM: TIM prende sempre quello del POCO. Per una SIM WindTre/Very in uno slot diverso servono i due file EFS con il nome di quello slot |
| SIM TIM nello slot 2 e poi di nuovo Very | Non provato: se il VoWiFi di Very smette di funzionare, controlla che i due file `_Subscription01` ci siano ancora e ricopiali |
| `nr5g_disable_mode` | Resta: nessun profilo lo riscrive |
| Modulo rimosso | Non cambia niente fino al prossimo ricaricamento, poi tornano gli MBN originali |
| Proprietà `sw_mbn_txt_path` cancellata | Al riavvio successivo il servizio ricarica: con il modulo resta tutto com'è, senza modulo tornano gli originali |
| Ripristino dati di fabbrica | Si perdono Magisk, modulo e proprietà; al primo avvio tornano gli MBN originali. Rifare i passi 3, 5 e 6. I file EFS e `nr5g_disable_mode` restano, perché stanno nel modem |
| Flash di una ROM o del firmware | Se si perde il root, al primo ricaricamento tornano gli originali: rifare i passi 3, 5 e 6 |

## Tornare all'originale

1. Rimuovi il modulo dall'app Magisk.
2. `adb shell su -c "resetprop -p --delete persist.radio.sw_mbn_txt_path"`
3. Riavvia e aspetta 5 minuti: il servizio ricarica gli MBN originali. Controlla con `getprop` che TIM sia di nuovo `0x0A012B09`.
4. `adb shell su -c "setprop persist.dbg.wfc_avail_ovr 0"` e ricomponi i due codici MIUI.
5. In EFS Explorer cancella i due file `_Subscription01` e, se vuoi, ricarica il `nr5g_disable_mode` originale.

Il firmware non è mai stato modificato: non serve riflasharlo. Il restore del QCN resta l'ultima risorsa se il telefono perde il segnale.

**Attenzione con PDC.** Non fare Remove di un profilo pensando di ricaricarlo con Load: sul Mi 10T il Load non funziona. Un profilo tolto torna solo con un ricaricamento del servizio Xiaomi (passo 6). Nel frattempo la SIM usa `ROW_Commercial`, il profilo generico: il VoLTE di solito funziona, il VoWiFi no.

## Diagnostica

- Profili attivi: `adb shell getprop | findstr /i mbn`
- Log del modulo: `adb shell su -c "cat /data/local/tmp/tim_mbn.log"`
- Stato IMS per SIM: `*#*#4636#*#*` → scegli la SIM in alto → ⋮ → View IMS Service Status
- Registro completo, da salvare entro qualche minuto da un avvio o da una prova fallita: `adb logcat -b all -d > log.txt`. Cosa cercarci:
    - `SW MBN will not update` oppure il caricamento dei profili: è il servizio Xiaomi;
    - `isVowifiEnabled=true` con `[0]` o `[1]`: VoWiFi attivo sulla SIM 1 o 2;
    - `NRM-I-1` con `transportType=WLAN registrationState=NOT_REG_OR_SEARCHING` sempre: il modem non attiva il Wi-Fi per la SIM 2 (mancano le impostazioni nell'MBN o i file EFS);
    - `CODE_REGISTRATION_ERROR` seguito da un motivo: rifiuto della registrazione IMS.
- Su Windows: `findstr /c:"SW MBN" log.txt`.

## Vodafone (non provato)

Vodafone offre il VoWiFi dal 4/2/2026, ma ufficialmente solo su alcuni Samsung, Google e, da fine marzo 2026, Apple ([MondoMobileWeb](https://www.mondomobileweb.it/?p=319771)). Nessuno Xiaomi è in lista, quindi difficilmente esiste un firmware Xiaomi con un MBN Vodafone Italia completo da cui copiarlo, come si è fatto per TIM.

Nel firmware del POCO F4 il profilo `Vodafone/VoLTE/Italy` non contiene `iwlan_s2b_config.xml`, `wlan_offload_config` né i file ANDSF. Li contengono invece altri profili del gruppo, per esempio Germania, Regno Unito, Paesi Bassi e Irlanda, con l'indirizzo dell'ePDG ricavato dalla SIM.

Una prova possibile, sperimentale:

1. Controlla dal PC se esiste l'indirizzo standard dell'ePDG Vodafone: `nslookup epdg.epc.mnc010.mcc222.pub.3gppnetwork.org`. Se non risponde, un profilo che ricava l'indirizzo dalla SIM non può funzionare.
2. Lascia sulla SIM Vodafone il suo profilo italiano e aggiungi, come per Very, i file EFS che mancano: `wlan_offload_config` (`02`) e `iwlan_s2b_config.xml` con i file ANDSF presi dal profilo Vodafone Germania. Per estrarli serve analizzare l'MBN, per esempio con gli strumenti di sbaresearch citati nelle fonti.
3. Se non basta, l'alternativa è attivare in PDC un profilo Vodafone straniero sulla SIM Vodafone, come si faceva con H3G Danimarca. Il rischio è lo stesso: impostazioni IMS di un altro operatore, con possibili problemi in roaming e nelle chiamate d'emergenza.

I punti incerti sono tre: il nome per-SIM dei file `/data/*.xml`, le impostazioni IMS del profilo Vodafone Italia (che potrebbero non permettere la registrazione sul Wi-Fi) e se Vodafone accetta telefoni non in lista.

## 5G SA

Lato telefono non c'è altro da fare: `nr5g_disable_mode` è a `00` e i file di `/policyman` non tolgono l'SA alla SIM dati.

- `carrier_policy.xml` contiene solo la policy DSS e viene riscritto a ogni cambio di SIM.
- `hardware_band_filtering.xml` esclude solo le bande mmWave.
- `generic_band_restrictions.xml` vale solo per USA, Singapore e Australia.
- `disable_sa_ndds.xml` toglie l'SA solo alla SIM che non è quella dati.

Con queste impostazioni Network Signal Guru mostra "NR-SA Power save": il modem è in modalità SA ma non trova una cella SA a cui agganciarsi. Restano due limiti che non dipendono dal telefono:

- l'SA di TIM è disponibile solo con la prova "TIM 5G+" a Roma, su invito;
- secondo l'amministratore del gruppo Telegram di Network Signal Guru e i dati di [cacombos](https://cacombos.com/device/M2007J3SG), i Mi 10T e Mi 10T Pro non hanno bande né combinazioni SA.

Se un giorno sarai in copertura SA con l'opzione attiva, in NSG controlla il messaggio UE Capability Information: se ci sono combinazioni di sole bande NR (per esempio n78 o n28 da sole) l'SA è possibile, altrimenti no. Non installare la ROM cinese per questo: il Redmi K30S cinese non ha la banda 20 né la n28.

## Cronologia del lavoro (23–24/11/2026)

1. **Analisi di partenza.** Entrambe le SIM usavano `TIM_Italy_Commercial` `0x0A012B09`; `carrier_wfc_ims_available_bool` era `false` per tutte le SIM. Analizzando il file, l'MBN TIM del Mi 10T è risultato senza configurazione VoWiFi.
2. **5G.** `nr5g_disable_mode` messo a `00` sullo slot 1; i file di `/policyman` analizzati uno per uno. Risultato: modalità SA attiva ma nessuna cella SA.
3. **MBN del POCO F4.** Scaricata la Fastboot ROM EEA 1.0.9.0 ed estratti TIM, H3G e Vodafone: il TIM del POCO contiene la configurazione VoWiFi.
4. **PDC.** Il Load non ha funzionato, nemmeno con l'MBN originale. Dopo un Remove del TIM le SIM sono finite su `ROW_Commercial`, con il VoLTE funzionante ma senza VoWiFi.
5. **Script e modulo.** La copia in `/data/adb` da riga di comando dava "Permission denied" anche da root, quindi è stato creato un modulo Magisk. Il bind mount ha funzionato (`mount=0`), ma il profilo non veniva ricaricato.
6. **Registro di avvio.** Ha mostrato la logica del servizio Xiaomi ("SW MBN will not update") e la proprietà `persist.radio.sw_mbn_txt_path`. Impostata con `//`, al riavvio sono stati ricaricati tutti i 104 profili, compreso il TIM del POCO: **VoWiFi TIM funzionante**.
7. **Very nello slot 2.** Con il modulo v2 la SIM ha preso l'H3G Italia del POCO e il VoLTE funzionava, ma il VoWiFi no. Il registro mostrava il Wi-Fi mai attivato per la SIM 2. Confrontando i profili sono emersi i due file mancanti. La prima versione dei file conteneva per errore il byte di intestazione `07`; corretta con i valori letti sul telefono, **VoWiFi Very funzionante** (24/11).

## Fonti

**Operatori**

- [TIM Voce WiFi (TIM)](https://www.tim.it/fisso-e-mobile/servizi/voce-wifi)
- [Guida al servizio TIM Voce WiFi (TIM, PDF)](https://risorsec.tim.it/content/dam/flytoco-areapubblica-aemfe/tim_it/pdf/fisso-e-mobile/servizi/voce-wifi/guida-servizio-voce-wifi.pdf)
- [TIM 5G+: il 5G Stand Alone arriva a Roma (TLCWorld)](https://tlcworld.it/tim-5g-plus-5g-stand-alone-roma-trial-motorola-prova-nsg/)
- [WindTre e Very, Wi-Fi Calling dal 2 dicembre 2022 (MondoMobileWeb)](https://www.mondomobileweb.it/?p=251949)
- [WindTre apre il Wi-Fi Calling a tutte le reti (SmartWorld)](https://www.smartworld.it/news/windtre-apre-wi-fi-calling-tutte-reti-italia.html)
- [Wind Tre ed Ericsson accendono il primo 5G SA in Italia (Ericsson)](https://www.ericsson.com/en/press-releases/3/2026/wind-tre-and-ericsson-switch-on-first-5g-standalone-network-in-italy)
- [Vodafone lancia il Wi-Fi Calling (MondoMobileWeb)](https://www.mondomobileweb.it/?p=314549)
- [Vodafone Wi-Fi Calling, lista dei dispositivi di maggio 2026 (MondoMobileWeb)](https://www.mondomobileweb.it/?p=319771)
- [Iliad avvia i test del Wi-Fi Calling (SmartWorld)](https://www.smartworld.it/news/wi-fi-calling-iliad-iniziati-test-italia.html)
- [Fastweb Mobile con WiFi-Calling (Fastweb)](https://www.fastweb.it/adsl-fibra-ottica/landing/mobile_res)

**Telefono e procedure**

- [Firmware POCO F4 (MIUIrom)](https://miuirom.org/phones/poco-f4)
- [Snapdragon 870 e modem X55 (Qualcomm)](https://www.qualcomm.com/products/mobile/snapdragon/smartphones/snapdragon-8-series-mobile-platforms/snapdragon-870-5g-mobile-platform)
- [Configurazione VoWiFi TIM dal firmware dello Xiaomi 12 Pro (gist)](https://gist.github.com/HandyMenny/d385689922d4ac3b95dcd20cf68f6e38)
- [TIM e le configurazioni generiche (FibraClick)](https://forum.fibra.click/d/35038-tim-lancia-il-vowifi-12122022/685)
- [Come attivare il VoWiFi su MIUI (Xiaomi)](https://www.mi.com/it/support/faq/details/KA-25978/)
- [Strumenti per gli MBN Qualcomm (sbaresearch)](https://github.com/sbaresearch/mbn-mcfg-tools)
- [Valori di nr5g_disable_mode (Teltonika)](https://community.teltonika.lt/t/feature-request-rutx50-5g-be-able-to-specify-nr-sa-or-nr-nsa/15441)
- [Bande e combinazioni del Mi 10T Pro (cacombos)](https://cacombos.com/device/M2007J3SG)
- [Scheda del Redmi K30S cinese (GSMArena)](https://www.gsmarena.com/xiaomi_redmi_k30s-10517.php)

Le segnalazioni dei forum sono prove di utenti, non comunicazioni degli operatori.
