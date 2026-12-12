# Model sonuçları (İş Paketi 2 - Zeynep Sevim Özkök)

Veri: Ecenur Çevik'in hazırladığı 6 sınıflı set (4.560 train / 549 val / 569 test).
Model seçimi ve eşikler yalnızca val setiyle yapıldı; test seti en sonda bir kez kullanıldı.

## Model karşılaştırması (val seti)

| Model | Girdi | Accuracy | Makro F1 | Cam kırılması recall |
|---|---|---|---|---|
| Random Forest | MFCC (80) | 0,887 | 0,734 | 0,00 |
| SVM (RBF) | MFCC (80) | 0,880 | 0,805 | 0,38 |
| **CNN** | Log-mel (128×173) | **0,978** | **0,969** | **1,00** |

CNN: 4 konvolüsyon bloğu (32-64-128-256 filtre), sınıf ağırlıklandırma (en fazla 10),
veri artırma (zaman kaydırma, gürültü, frekans/zaman maskeleme), val makro F1'e göre
erken durdurma (en iyi: 52. epoch).

## Uyarı eşikleri (val seti)

| Sınıf | Eşik | Val recall | Val yanlış alarm |
|---|---|---|---|
| Siren | 0,60 | 1,00 | %0 |
| Cam kırılması | 0,50 | 1,00 | %0,2 |

Eşikler, aynı sonucu veren aralığın kenarından değil ortasından seçildi
(cam kırılmasında 0,90'da recall 0,625'e düşüyor).

## Test seti (son ölçüm, 569 kayıt)

| Metrik | Değer |
|---|---|
| Accuracy | 0,868 |
| Makro F1 | 0,881 |
| Siren recall | 0,70 |
| Cam kırılması recall | 1,00 (8/8) |
| Siren uyarısı: recall / yanlış alarm | 0,67 / %0 |
| Cam kırılması uyarısı: recall / yanlış alarm | 1,00 / %0 |

## Hata analizi

- **Siren → İnsan (23 kayıt):** En kritik hata; arka planda insan sesi olan sokak kayıtları.
- **Trafik → İnşaat (25 kayıt):** İkisi de sürekli, düşük frekanslı motor gürültüsü içeriyor.
- **Val–test farkı:** Test fold'ları farklı kayıt ortamlarından geliyor; val seti
  performansı olduğundan iyi göstermiş.
- **Cam kırılması:** Testte 8/8 doğru, ancak örnek sayısı çok az.

## Sınırlılıklar ve gelecek çalışmalar

- Model her sese 6 sınıftan birini verir; API'de güven 0,5'in altındaysa `belirsiz` döner.
- Telefon mikrofonu ve üst üste binen sesler performansı düşürebilir; gerçek ortam
  testleri Aşama 4'te yapılacak.
- Karışık ortam sesleriyle veri artırma, çapraz doğrulama ve daha fazla cam kırılması
  örneği ile siren hatası azaltılabilir.

## Yeniden üretme (Colab)

```bash
python ml/training/train_baseline.py --data-dir /content/drive/MyDrive/cevresel_ses --out-dir /content/drive/MyDrive/ses_modeller
python ml/training/train_cnn.py       --data-dir /content/drive/MyDrive/cevresel_ses --out-dir /content/drive/MyDrive/ses_modeller
python ml/evaluation/select_thresholds.py --model-dir /content/drive/MyDrive/ses_modeller --data-dir /content/drive/MyDrive/cevresel_ses
python ml/evaluation/evaluate.py       --model-dir /content/drive/MyDrive/ses_modeller --data-dir /content/drive/MyDrive/cevresel_ses
python ml/training/export_onnx.py      --model-dir /content/drive/MyDrive/ses_modeller   # API için
```
