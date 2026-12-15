# VoWiFi TIM e WindTre/Very su Xiaomi Mi 10T / 10T Pro e Mi 10 Pro

Il Mi 10T, il Mi 10T Pro e il Mi 10 Pro hanno il modem Snapdragon X55, che il VoWiFi lo sa fare, ma il loro firmware non contiene la configurazione VoWiFi di TIM. Il POCO F4 ha lo stesso modem e un firmware più recente, che invece la contiene. Questo repository fa caricare al modem i profili operatore (MBN) del POCO F4 con un modulo Magisk, senza modificare il firmware del telefono.

Il repository contiene il modulo, gli script e la documentazione. **Non contiene firmware**: gli MBN vanno estratti dalla ROM ufficiale del POCO F4, e gli script controllano che siano quelli giusti.

> [!WARNING]
> - Servono bootloader sbloccato, root con Magisk e gli strumenti Qualcomm (QPST). Se non li conosci, non iniziare da qui.
> - Prima di tutto fai un backup completo del modem (QCN e file EFS). Calibrazione radio e IMEI non si recuperano senza.
> - Provato solo sui due telefoni elencati sotto. Su altri modelli percorsi e comportamento possono essere diversi.
> - TIM dichiara il VoWiFi solo sui telefoni della sua lista: su un modello non in lista il servizio non è garantito.
> - Con il VoWiFi in modalità aereo il 112 non deve contare sul Wi-Fi: è il motivo per cui gli operatori tengono spenta questa funzione.
> - Tutto è reversibile senza riflashare, ma lo fai a tuo rischio.

## Stato

| Telefono | ROM | TIM | WindTre / Very | Modalità aereo | 5G SA |
| --- | --- | --- | --- | --- | --- |
| Mi 10T Pro (M2007J3SG) | MIUI 14 EEA (V14.0.1.0.SJDEUXM), Android 12 | Funziona | Funziona (Very, slot 2) | Funziona con entrambe | No |
| Mi 10 Pro cinese (M2001J1C) | xiaomi.eu 14.0.4.0, Android 13 | Funziona (modulo solo TIM) | Funzionava già con il suo profilo | File preparato, non ancora provato | Non provato |

Il Mi 10T (M2007J3SY) usa lo stesso firmware e lo stesso modem del Mi 10T Pro e dovrebbe comportarsi allo stesso modo, ma non è stato provato. Nella documentazione "Mi 10T" indica il Mi 10T Pro provato.

## Come funziona, in breve

- Il VoWiFi richiede tre cose: la SIM abilitata dall'operatore, un profilo nel modem con la configurazione VoWiFi, e Android che mostri l'interruttore.
- Sugli Xiaomi con X55 i profili li carica il servizio radio di Xiaomi, e solo quando crede che la lista dei profili sia cambiata. Il modulo Magisk sostituisce i file del profilo TIM (e H3G Italia) con quelli del POCO F4; una proprietà di sistema forza il ricaricamento.
- Per WindTre/Very il profilo H3G del POCO non basta: mancano due file, da aggiungere a mano nell'EFS del modem.

Tutti i dettagli e i diagrammi sono in [docs/basi-tecniche.md](docs/basi-tecniche.md); la procedura completa, con la diagnostica e il ripristino, è in [docs/guida.md](docs/guida.md).

## Contenuto

```
module/      il modulo Magisk, senza MBN (module.prop, post-fs-data.sh, META-INF)
mbn/         qui metti gli MBN estratti dal POCO F4 (ignorati da git)
scripts/     verifica degli MBN, creazione del modulo, file EFS, modalità aereo
             (.ps1 per Windows, .sh per Linux e macOS)
docs/        guida completa e basi tecniche
dist/        file creati dagli script (ignorati da git)
```

## Cosa serve

- Bootloader sbloccato e root con Magisk.
- PC con QPST (QPST Configuration, EFS Explorer, PDC, Software Download), driver Qualcomm, platform-tools (adb) e 7-Zip.
- Circa 6 GB di spazio per scaricare la ROM del POCO F4.

Gli script per Windows si lanciano dalla cartella del repository con `powershell -ExecutionPolicy Bypass -File scripts\<nome>.ps1`.

## Procedura

I passi corrispondono a quelli di [docs/guida.md](docs/guida.md), dove ci sono anche le schermate da controllare e cosa fare se qualcosa non va.

**1. Porta diagnostica e backup.** Abilita la porta diagnostica e fai il backup del QCN e dei file EFS (guida, passi 1 e 2):

```
adb shell su -c "setprop sys.usb.config diag,diag_mdm,qdss,qdss_mdm,serial_cdev,dpl,rmnet,adb"
```

**2. Lato Android.** Componi `*#*#86583#*#*` e `*#*#869434#*#*` finché dicono "carrier check disabled", poi:

```
adb shell su -c "setprop persist.dbg.wfc_avail_ovr 1"
```

**3. MBN dal POCO F4.** Scarica la Fastboot ROM **EEA 1.0.9.0.ULMEUXM** del POCO F4 ([MIUIrom](https://miuirom.org/phones/poco-f4)). Con 7-Zip apri il `.tgz`, estrai `images/modem.img`, apri `modem.img` e vai in `image/modem_pr/mcfg/configs/mcfg_sw/generic/EU`. Copia in `mbn/`:

| File nel firmware | Nome in `mbn/` | Byte | MD5 |
| --- | --- | --- | --- |
| `TIM/Commercial/Italy/mcfg_sw.mbn` | `tim_poco.mbn` | 51268 | `e7159c92c28fbf996bf5e5c9f9dfb060` |
| `H3G/Commercial/Italy/mcfg_sw.mbn` | `h3g_poco.mbn` (solo per WindTre/Very) | 53304 | `9db027b26f8ce1cf176b1368494b8050` |

Poi controlla:

```
powershell -ExecutionPolicy Bypass -File scripts\verifica_mbn.ps1
sh scripts/verifica_mbn.sh
```

**4. Modulo Magisk.** Crea lo zip e installalo da Magisk (Moduli → Installa da memoria), poi riavvia:

```
powershell -ExecutionPolicy Bypass -File scripts\crea_modulo.ps1
powershell -ExecutionPolicy Bypass -File scripts\crea_modulo.ps1 -Variante solo-tim
sh scripts/crea_modulo.sh [completo|solo-tim]
```

Usa `solo-tim` se l'altra SIM ha già un profilo con il VoWiFi funzionante che non vuoi toccare. Lo zip finisce in `dist/`; copialo con `adb push dist/vowifi_mbn_tim_h3g.zip /sdcard/Download/`.

**5. Forzare il ricaricamento dei profili.** Imposta un percorso della lista che il modem non ha ancora visto: `//` la prima volta, `/./` la seconda.

```
adb shell su -c "setprop persist.radio.sw_mbn_txt_path /readonly/firmware/image/modem_pr/mcfg/configs/mcfg_sw//mbn_eea.txt"
```

Riavvia e aspetta 5 minuti senza toccare niente. Poi:

```
adb shell su -c "cat /data/local/tmp/tim_mbn.log"
adb shell getprop | findstr /i mbn
```

Il log deve dire `mount=0` con le dimensioni 51268 e 53304; `getprop` deve mostrare `TIM_Italy_Commercial(0x0A012B04)` e, per Very, `H3G_Italy_Commercial(0x0A012A0B)`. Se un profilo non è quello giusto, attivalo in PDC (Activate) o, sul Mi 10 Pro, con lo strumento `*#*#663368378#*#*` (Act, oppure update e poi Act).

**6. Solo WindTre/Very: due file EFS.** Crea i file per lo slot della SIM e caricali con EFS Explorer → tasto destro in uno spazio vuoto della cartella → **Copy item file from PC**:

```
powershell -ExecutionPolicy Bypass -File scripts\crea_file_efs.ps1 -Slot 2
sh scripts/crea_file_efs.sh 2
```

| File (slot 2) | Cartella EFS | Contenuto |
| --- | --- | --- |
| `wlan_offload_config_Subscription01` | `/nv/item_files/data/wlan_config/` | `02` |
| `wifi_config_Subscription01` | `/nv/item_files/modem/mmode/` | `00 01 01 05 00 00 00 00 00 00 00` |

Per lo slot 1 i nomi sono senza `_Subscription01`.

**7. Facoltativo: VoWiFi in modalità aereo.** Con EFS Explorer copia sul PC `/efsprofiles/overideconfig` (slot 1) e `/efsprofiles/overideconfig_Subscription01` (slot 2), e tieni una copia degli originali. Poi:

```
powershell -ExecutionPolicy Bypass -File scripts\modalita_aereo.ps1 -Percorso overideconfig_Subscription01
sh scripts/modalita_aereo.sh overideconfig_Subscription01
```

Lo script imposta `*enableRegistrationInLPM = 2` (o aggiunge la sezione, se manca) in una copia dentro `dist/modalita_aereo/`. Trascina la copia in `/efsprofiles/`, conferma la sovrascrittura e riavvia. I file vanno presi dal telefono stesso: dipendono dal profilo attivo e non si copiano da un telefono all'altro. Con `-Valore 1` (o `1` come secondo argomento) si torna a bloccarlo.

**8. Prova.** `*#*#4636#*#*` → scegli la SIM → View IMS Service Status. Per forzare il Wi-Fi, imposta per un momento il tipo di rete su GSM only e aspetta 1–2 minuti.

## Tornare indietro

1. Rimuovi il modulo da Magisk.
2. `adb shell su -c "resetprop -p --delete persist.radio.sw_mbn_txt_path"`, riavvia e aspetta 5 minuti: tornano i profili originali.
3. `adb shell su -c "setprop persist.dbg.wfc_avail_ovr 0"` e ricomponi i due codici MIUI.
4. Con EFS Explorer cancella i file aggiunti al passo 6 e ricarica gli `overideconfig` originali.

Non fare Remove di un profilo in PDC pensando di ricaricarlo con Load: su questi telefoni il Load non funziona.

## Domande frequenti

**Funziona anche con Vodafone, Iliad o Fastweb?** Non per ora. Il profilo Vodafone Italia, anche nel firmware del POCO, non contiene il VoWiFi; nel firmware non ci sono profili Iliad e Fastweb. Vedi la sezione Vodafone della guida.

**E il 5G SA?** Lato modem si può abilitare (`nr5g_disable_mode` a `00`), ma il Mi 10T Pro probabilmente non dichiara bande SA alla rete. Vedi la sezione 5G SA della guida.

**Sopravvive ai riavvii?** Sì. Quando invece il modem riattiva un profilo (cambio di SIM o nuovo ricaricamento), può riscrivere o cancellare i file messi a mano ai passi 6 e 7: in quel caso controllali e ricaricali. Il modulo e i profili del POCO restano.

## Crediti

- [HandyMenny](https://gist.github.com/HandyMenny/d385689922d4ac3b95dcd20cf68f6e38): configurazione VoWiFi di TIM dal firmware dello Xiaomi 12 Pro, da cui è partita l'idea.
- [Stavros](https://notes.stavros.io/software/getting-vowifi-working-on-xiaomi-eu): VoWiFi su Xiaomi con lo strumento MBN.
- [sbaresearch/mbn-mcfg-tools](https://github.com/sbaresearch/mbn-mcfg-tools): strumenti per leggere gli MBN.
- [catxeon/qcom-efs-browser](https://github.com/catxeon/qcom-efs-browser): alternativa a EFS Explorer sul telefono.
- [FibraClick](https://forum.fibra.click/d/35038-tim-lancia-il-vowifi-12122022/685), [cacombos](https://cacombos.com/device/M2007J3SG) e il gruppo Telegram di Network Signal Guru.

## Licenza

Script e documentazione sono sotto licenza MIT (vedi [LICENSE](LICENSE)). Firmware e MBN restano di Xiaomi e Qualcomm e non sono inclusi.
