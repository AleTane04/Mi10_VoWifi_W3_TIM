# Metti qui gli MBN del POCO F4

Questa cartella resta vuota nel repository: gli MBN sono firmware Xiaomi/Qualcomm e non si possono ridistribuire.

Estraili dalla Fastboot ROM **EEA 1.0.9.0.ULMEUXM** del POCO F4 (vedi il passo 3 del README) e rinominali così:

| File nel firmware (`image/modem_pr/mcfg/configs/mcfg_sw/generic/EU/…`) | Nome qui | Byte | MD5 |
| --- | --- | --- | --- |
| `TIM/Commercial/Italy/mcfg_sw.mbn` | `tim_poco.mbn` | 51268 | `e7159c92c28fbf996bf5e5c9f9dfb060` |
| `H3G/Commercial/Italy/mcfg_sw.mbn` | `h3g_poco.mbn` | 53304 | `9db027b26f8ce1cf176b1368494b8050` |

`h3g_poco.mbn` serve solo per WindTre/Very. Poi lancia `scripts/verifica_mbn` per controllarli.
