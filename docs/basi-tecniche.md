# Mi 10T Pro e Mi 10 Pro: basi tecniche (EFS, MBN, VoWiFi)

## I tre livelli

Il VoWiFi funziona solo se tre livelli dicono sì insieme: la rete dell'operatore, il modem del telefono e Android. Ogni modifica fatta sul Mi 10T Pro (M2007J3SG, qui chiamato "Mi 10T") e sul Mi 10 Pro tocca uno solo di questi livelli, e la [guida pratica](guida.md) è il posto dove trovare i passi; questo documento spiega il perché.

- **Operatore**: la rete mobile, dove passa il VoLTE, e l'ePDG, il server attraverso cui il VoWiFi entra nella rete dell'operatore da Internet. Qui non si tocca niente: la SIM deve solo avere VoLTE e VoWiFi abilitati.
- **Modem** (Snapdragon X55): un computer separato con un suo file system, l'EFS. Contiene i profili degli operatori (MBN), le impostazioni (file EFS) e lo stack IMS, che gestisce VoLTE e VoWiFi. Quasi tutto il lavoro è stato qui.
- **Android e MIUI**: il servizio radio di Xiaomi, che carica i profili nel modem, e la parte Telephony, che decide se mostrare l'interruttore "Effettua chiamate tramite WLAN".

![Il VoWiFi passa per tre livelli; quasi tutto il lavoro è nel modem](img/tre-livelli.png)

Lo stack IMS del modem parla con la rete mobile (VoLTE) o con l'ePDG (VoWiFi); Android carica i profili e decide se mostrare l'interruttore.

## L'EFS del modem

L'EFS (Embedded File System, versione EFS2) è il file system del modem: tutte le sue impostazioni stanno lì. Il modem non ha una memoria propria: l'EFS sta in partizioni della memoria del telefono, sul Mi 10T `mdm1m9kefs1`, `mdm1m9kefs2` e `mdm1m9kefs3`, che Android mette a disposizione del modem. Le copie sono più di una, così una scrittura interrotta non rovina tutto.

| Tipo | Dove | Esempi | Come si modifica |
| --- | --- | --- | --- |
| NV numerati | Non sono file: si leggono nel QCN | L'IMEI | Con QPST, e sull'IMEI mai |
| Item file | `/nv/item_files/…` | `nr5g_disable_mode` (1 byte), `wlan_offload_config` (1 byte), `wifi_config` (11 byte) | EFS Explorer → "Copy item file from PC"; si scrivono con un editor esadecimale |
| File normali | `/policyman`, `/efsprofiles`, `/data` | `carrier_policy.xml`, `overideconfig`, `iwlan_s2b_config.xml` | Si trascinano in EFS Explorer; sono spesso di testo |

**Una copia per SIM.** Le impostazioni che dipendono dalla SIM esistono due volte: senza suffisso per lo slot 1 e con `_Subscription01` per lo slot 2, per esempio `overideconfig` e `overideconfig_Subscription01`.

**Le zone da non toccare.** `/nv/item_files/rfnv/…` contiene la calibrazione radio del singolo telefono, e gli NV contengono l'identità (IMEI). Sono dati unici: se si rovinano, si recuperano solo da un backup fatto su quel telefono. VoWiFi e 5G non li toccano mai.

**Tre backup diversi.** Il QCN (QPST Software Download) contiene NV numerati, item file e `rfnv`. Il backup da EFS Explorer contiene i file trascinati uno per uno. Le partizioni salvate con `dd` sono una copia grezza di tutto. Nessuno dei tre va condiviso: contengono l'IMEI.

## Profili operatore: MBN e MCFG

Un profilo operatore (`mcfg_sw.mbn`, MCFG = Modem ConFiGuration) è un elenco di impostazioni che il modem scrive nell'EFS quando lo attiva. Se il VoWiFi c'è o non c'è dipende quasi sempre da quali file il profilo scrive.

- **Com'è fatto.** È un file ELF con un segmento di hash per l'integrità. Dentro c'è un elenco di voci, ognuna del tipo "scrivi questo contenuto in questo file EFS" o "imposta questo NV", più i dati per riconoscere la SIM a cui si applica (operatore e PLMN, la coppia di codici paese e rete: TIM è 222-01).
- **HW e SW.** L'HW MBN descrive l'hardware (`SR_DSDS-SDX55_Fusion`) e non si tocca. Gli SW MBN sono i profili degli operatori (`TIM_Italy_Commercial`, `H3G_Italy_Commercial`, …), uno attivo per ogni SIM.
- **Attivazione.** Quando un profilo viene attivato su una SIM, il modem cancella le voci del profilo precedente e scrive quelle nuove. Una modifica fatta a mano in un file del profilo, come `overideconfig`, sparisce alla riattivazione successiva.
- **Scelta automatica.** Con `/nv/item_files/mcfg/mcfg_autoselect_by_uim` attivo, il modem guarda la SIM e attiva il profilo corrispondente. Nel 2021 era questo a sostituire H3G Danimarca con H3G Italia a ogni riavvio. Il valore `NV#71546=7` che Xiaomi mostra accanto al profilo è probabilmente questa impostazione: `7` = attiva su tutte le SIM.
- **Il byte di intestazione.** Nel profilo ogni contenuto comincia con un byte `07` che nel file sul telefono non c'è: `wlan_offload_config` vale `07 02` nell'MBN e `02` nell'EFS.

| Profilo | Versione | Configurazione VoWiFi |
| --- | --- | --- |
| TIM del Mi 10T e del Mi 10 Pro | `0x0A012B09` | Nessuna |
| TIM del POCO F4 (EEA 1.0.9.0) | `0x0A012B04` | `iwlan_s2b_config.xml`, `wlan_offload_config`, `wifi_config`, regole ANDSF |
| H3G Italia del POCO F4 | `0x0A012A0B` | Solo `iwlan_s2b_config.xml`: mancano `wlan_offload_config` e `wifi_config` |
| Vodafone Italia del POCO F4 | — | Nessuna |

Il numero di versione non dice quale profilo è più recente o più completo: quello del POCO ha un numero più basso ma contiene il VoWiFi.

## Come Xiaomi carica i profili

Su questi Xiaomi i profili non li carica PDC ma il servizio radio di Xiaomi, e solo quando la lista dei profili "cambia". Lo dice il registro di avvio, ed è il punto meno documentato di tutto il lavoro.

1. I profili stanno nel firmware del modem, montato in sola lettura in `/vendor/firmware_mnt/image/modem_pr/mcfg/configs/mcfg_sw` (266 file sul Mi 10T).
2. A ogni avvio Android li copia in `/data/vendor/modem_config`.
3. Dopo circa 60 secondi il servizio (`xiaomi_qcril_mbn`) confronta il percorso della lista da usare (`mbn_eea.txt`) con quello salvato nel modem (`/nv/item_files/mcfg/rfs_cust_params`). Se coincidono scrive "SW MBN will not update" e non carica niente; se sono diversi ricarica tutti i profili della lista (104 sul Mi 10T).
4. Il modem attiva per ogni SIM il profilo corrispondente e lo scrive nell'EFS.

![Un profilo arriva nell'EFS solo se il servizio Xiaomi ricarica la lista](img/percorso-profili.png)

Senza la proprietà il servizio non ricarica, e senza il modulo ricaricherebbe i profili originali: servono entrambi.

I quattro interventi, ciascuno su un punto di questo percorso:

| Intervento | Dove agisce | Perché |
| --- | --- | --- |
| Modulo Magisk con *bind mount* | Firmware (punto 1) | Il firmware è in sola lettura. Il modulo appoggia il file del POCO sopra l'originale prima della copia: chi legge quel percorso trova il file del POCO, il firmware resta intatto e togliendo il modulo torna tutto com'era |
| Proprietà `persist.radio.sw_mbn_txt_path` | Servizio Xiaomi (punto 3) | Lo stesso file scritto con `//` o `/./` è una stringa diversa: il servizio crede che la lista sia cambiata e ricarica tutto |
| Activate in PDC o nello strumento `*#*#663368378#*#*` | Modem (punto 4) | Attiva a mano un profilo su una SIM. Il Load di PDC sul Mi 10T non funziona; lo strumento del Mi 10 Pro sa anche forzare il ricaricamento (update) |
| File corretti a mano con EFS Explorer | EFS | Per ciò che il profilo non scrive: i due file di Very e la riga della modalità aereo. Sono le modifiche più fragili, perché la riattivazione del profilo le sovrascrive |

Un profilo tolto con Remove in PDC torna solo con un ricaricamento del servizio: nel frattempo la SIM usa `ROW_Commercial`, il profilo generico.

## Come funziona il VoWiFi

VoLTE e VoWiFi sono la stessa cosa, una telefonata su IP gestita dallo stack IMS nel modem; cambia solo la strada per arrivare al server IMS dell'operatore.

- **VoLTE.** Il modem apre sulla rete 4G una connessione dati dedicata (APN `ims`) e si registra al server IMS con il protocollo SIP.
- **VoWiFi.** Dal Wi-Fi il telefono è su Internet, fuori dalla rete dell'operatore, e deve entrare da una porta, l'**ePDG**:
  1. ricava l'indirizzo dell'ePDG dalla SIM: per TIM (222-01) `epdg.epc.mnc001.mcc222.pub.3gppnetwork.org`;
  2. apre un tunnel cifrato IPsec negoziato con IKEv2, autenticandosi con la SIM (EAP-AKA, la stessa chiave segreta della rete mobile);
  3. dentro il tunnel fa la stessa registrazione IMS del VoLTE.

| File EFS | A cosa serve | Cosa succede senza |
| --- | --- | --- |
| `/data/iwlan_s2b_config.xml` | Come trovare l'ePDG e quali parametri di cifratura usare | Nessun tunnel. Con TIM non bastano profili generici come H3G Danimarca o Vodafone Germania: servono i parametri di TIM, che secondo gli utenti usa anche uno Pseudo-ID per proteggere l'identità della SIM |
| `/nv/item_files/data/wlan_config/wlan_offload_config` | Abilita l'uso del Wi-Fi per quella SIM | Il modem non apre mai il Wi-Fi per la SIM: nel registro `transportType=WLAN registrationState=NOT_REG_OR_SEARCHING`. Era il problema di Very |
| `/nv/item_files/modem/mmode/wifi_config` | Impostazioni del Wi-Fi lato modem | Mancava anch'esso nel profilo H3G del POCO |
| Regole ANDSF | Quando preferire Wi-Fi o rete mobile | — |
| `/efsprofiles/overideconfig` | Impostazioni dello stack IMS, tra cui `enableRegistrationInLPM` | Con `1`, o senza la riga, niente VoWiFi in modalità aereo; con `2` sì |

Gli operatori italiani tengono spento il VoWiFi in modalità aereo soprattutto per le chiamate d'emergenza: con la radio mobile spenta la rete non riceve la posizione del telefono.

## Il lato Android

Anche con il modem pronto, Android mostra l'interruttore del VoWiFi solo se le sue regole per l'operatore lo prevedono. Sul Mi 10T non lo prevedevano per nessun operatore.

- **Carrier config.** È l'insieme delle regole di Android per ogni operatore. Sul Mi 10T `carrier_wfc_ims_available_bool` era `false` per tutte le SIM: niente interruttore.
- **Override di debug.** `persist.dbg.wfc_avail_ovr = 1` dice ad Android che il VoWiFi è disponibile comunque. Vale per tutte le SIM e non tocca il modem.
- **Codici MIUI.** `*#*#86583#*#*` (VoLTE) e `*#*#869434#*#*` (VoWiFi) tolgono il controllo che MIUI fa sull'elenco degli operatori.

Questi tre interventi decidono solo se l'interruttore compare: senza la configurazione nel modem, l'interruttore c'è ma il VoWiFi non si registra.

## Il 5G SA

Il 5G SA richiede tre condizioni; sul Mi 10T quella del telefono è soddisfatta, mancano quelle della rete e, con ogni probabilità, dell'hardware.

| Condizione | Stato sul Mi 10T |
| --- | --- |
| Modem: `nr5g_disable_mode` a `00` e `/policyman` che non toglie l'SA alla SIM dati | Fatto. `disable_sa_ndds.xml` toglie l'SA solo alla SIM che non è quella dati; `hardware_band_filtering.xml` esclude solo le bande mmWave |
| Rete: SIM abilitata all'SA | TIM lo offre solo con la prova "TIM 5G+" a Roma, su invito |
| Hardware: bande SA dichiarate alla rete (messaggio UE Capability Information) | Secondo cacombos e l'amministratore del gruppo di Network Signal Guru, i Mi 10T e Mi 10T Pro non dichiarano bande né combinazioni SA |

Con queste impostazioni Network Signal Guru mostra "NR-SA Power save": il modem cerca celle SA ma non le trova.

## Glossario

| Termine | Significato |
| --- | --- |
| ANDSF | Regole che dicono al telefono quando usare il Wi-Fi o la rete mobile |
| APN `ims` | Connessione dati dedicata alla voce, separata da quella per Internet |
| *Bind mount* | Far comparire un file al posto di un altro in un percorso, senza modificare l'originale |
| EAP-AKA | Autenticazione con la chiave segreta della SIM, usata per aprire il tunnel VoWiFi |
| EFS / EFS2 | File system del modem Qualcomm |
| ePDG | Server dell'operatore che accoglie il tunnel VoWiFi da Internet |
| IKEv2 / IPsec | Protocolli che negoziano e cifrano il tunnel verso l'ePDG |
| IMS | Rete dell'operatore che gestisce chiamate e SMS su IP (VoLTE, VoWiFi) |
| Item file | Piccolo file binario sotto `/nv/item_files/` con un'impostazione |
| LPM | Low Power Mode: la modalità aereo vista dal modem |
| MBN / MCFG | Profilo di configurazione del modem; SW = operatore, HW = hardware |
| NV | Impostazione numerata del modem (per esempio l'IMEI) |
| PDC | Strumento QPST che mostra, attiva e toglie i profili MBN |
| PLMN | Coppia di codici paese e rete (TIM = 222-01) |
| QCN | Backup QPST con NV, item file e calibrazione |
| `rfnv` | Calibrazione radio del singolo telefono |
| SIP | Protocollo delle chiamate su IP |
| `_Subscription01` | Suffisso dei file per la SIM nello slot 2 |
| UE Capability | Messaggio con cui il modem dichiara alla rete bande e funzioni |

## Fonti

- [Guida pratica completa](guida.md)
- [Configurazione VoWiFi TIM dal firmware dello Xiaomi 12 Pro (gist di HandyMenny)](https://gist.github.com/HandyMenny/d385689922d4ac3b95dcd20cf68f6e38)
- [TIM e le configurazioni generiche (FibraClick)](https://forum.fibra.click/d/35038-tim-lancia-il-vowifi-12122022/685)
- [VoWiFi su Xiaomi con lo strumento MBN (Stavros)](https://notes.stavros.io/software/getting-vowifi-working-on-xiaomi-eu)
- [Firmware POCO F4 (MIUIrom)](https://miuirom.org/phones/poco-f4)
- [Snapdragon 870 e modem X55 (Qualcomm)](https://www.qualcomm.com/products/mobile/snapdragon/smartphones/snapdragon-8-series-mobile-platforms/snapdragon-870-5g-mobile-platform)
- [Strumenti per gli MBN Qualcomm (sbaresearch)](https://github.com/sbaresearch/mbn-mcfg-tools)
- [qcom-efs-browser, alternativa a EFS Explorer sul telefono (catxeon)](https://github.com/catxeon/qcom-efs-browser)
- [TIM Voce WiFi (TIM)](https://www.tim.it/fisso-e-mobile/servizi/voce-wifi)
- [Bande e combinazioni del Mi 10T Pro (cacombos)](https://cacombos.com/device/M2007J3SG)
- [Valori di nr5g\_disable\_mode (Teltonika)](https://community.teltonika.lt/t/feature-request-rutx50-5g-be-able-to-specify-nr-sa-or-nr-nsa/15441)

I dati su profili, versioni e file vengono dall'analisi degli MBN e dei registri dei due telefoni (23 novembre – 8 dicembre 2026).
