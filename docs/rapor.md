# Veri Dağılım Raporu

Toplam kayıt: 5678  
Ön işleme: mono, 22050 Hz, 4 sn, tepe normalizasyonu; log-mel 128 bant (128x173)

## Sınıf / bölme dağılımı

| label         |   train |   val |   test |   toplam |   ESC-50 |   UrbanSound8K |
|:--------------|--------:|------:|-------:|---------:|---------:|---------------:|
| trafik        |     842 |    97 |    101 |     1040 |       40 |           1000 |
| siren         |     788 |    90 |     91 |      969 |       40 |            929 |
| korna         |     388 |    40 |     41 |      469 |       40 |            429 |
| insaat        |    1622 |   182 |    196 |     2000 |        0 |           2000 |
| insan         |     896 |   132 |    132 |     1160 |      160 |           1000 |
| cam_kirilmasi |      24 |     8 |      8 |       40 |       40 |              0 |

## Eşleşme tablosu

| Kaynak | Özgün etiket | Hedef sınıf |
|---|---|---|
| UrbanSound8K | engine_idling | trafik |
| UrbanSound8K | siren | siren |
| UrbanSound8K | car_horn | korna |
| UrbanSound8K | jackhammer | insaat |
| UrbanSound8K | drilling | insaat |
| UrbanSound8K | children_playing | insan |
| ESC-50 | engine | trafik |
| ESC-50 | siren | siren |
| ESC-50 | car_horn | korna |
| ESC-50 | laughing | insan |
| ESC-50 | coughing | insan |
| ESC-50 | crying_baby | insan |
| ESC-50 | sneezing | insan |
| ESC-50 | glass_breaking | cam_kirilmasi |

Sessiz olarak işaretlenen kayıt: 1

En az örnekli sınıf: cam_kirilmasi (40) -> sınıf ağırlıklandırma / veri artırma gerekir.