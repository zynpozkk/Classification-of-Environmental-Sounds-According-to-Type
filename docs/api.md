# Tahmin API'si (İş Paketi 2 → İş Paketi 3 teslimi)

Mobil uygulamanın ses dosyasını gönderip sınıf, güven skoru ve uyarı bilgisini
aldığı FastAPI servisi.

## Çalıştırma

```bash
cd backend
python -m pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Açılmadan önce şu dosyalar yerinde olmalı:

| Dosya | Nereden | GitHub'da mı? |
|---|---|---|
| `ml/models/cnn_best.onnx` | Drive → `ses_modeller/` (`export_onnx.py` ile üretilir) | Hayır (`.gitignore`) |
| `ml/configs/norm.json` | Drive → `ses_modeller/` | Evet |
| `ml/configs/thresholds.json` | Repoda | Evet |
| `ml/data/metadata/label_order.json` | Repoda | Evet |

Model onnxruntime ile çalışır, sunucuda TensorFlow gerekmez. `.onnx` yoksa
`cnn_best.keras` TensorFlow ile yüklenir.

Tarayıcıdan deneme: `http://localhost:8000/docs`

Telefondan erişim: telefon ve bilgisayar aynı Wi-Fi'da olmalı; adres
`http://<bilgisayarın-yerel-IP'si>:8000` olur (Windows'ta `ipconfig` → IPv4).
Android emülatöründen bilgisayara: `http://10.0.2.2:8000`.

## Uç noktalar

### `GET /health`
```json
{"status": "ok"}
```

### `POST /predict/`

- Biçim: `multipart/form-data`
- Alan adı: **`audio`**
- Desteklenen türler: `.wav` (önerilen), `.mp3`, `.flac`, `.ogg`; `.m4a` / `.aac`
  yalnızca sunucuda ffmpeg kuruluysa. En fazla 10 MB.
- Ses mono'ya, 22.050 Hz'e ve 4 saniyeye çevrilir (uzunsa ilk 4 sn alınır).
  **Mobil kayıtların 4 sn civarında ve WAV olması önerilir.**

Örnek istek:
```bash
curl -F "audio=@kayit.wav" http://localhost:8000/predict/
```

Başarılı cevap (`200`):
```json
{
  "label": "siren",
  "confidence": 0.9312,
  "label_tr": "Siren",
  "is_uncertain": false,
  "alert": true,
  "alert_type": "siren",
  "probabilities": {
    "trafik": 0.0101, "siren": 0.9312, "korna": 0.0207,
    "insaat": 0.0055, "insan": 0.0311, "cam_kirilmasi": 0.0014
  },
  "filename": "kayit.wav",
  "processing_ms": 184.5
}
```

| Alan | Açıklama |
|---|---|
| `label` | `trafik`, `siren`, `korna`, `insaat`, `insan`, `cam_kirilmasi` ya da `belirsiz` |
| `confidence` | En yüksek olasılık (0–1). `PredictionResult` modeli bu iki alanı zaten okuyor. |
| `label_tr` | Ekranda gösterilecek Türkçe ad |
| `is_uncertain` | Güven 0,5'in altındaysa `true`, `label` = `belirsiz` |
| `alert` | `true` ise uyarı gösterilmeli |
| `alert_type` | `siren`, `cam_kirilmasi` ya da `null` |
| `probabilities` | Her sınıfın olasılığı |
| `processing_ms` | Sunucudaki işlem süresi (gecikme ölçümü için) |

Uyarı kuralı: siren olasılığı ≥ 0,60 ya da cam kırılması olasılığı ≥ 0,50 ise
`alert = true`. Bu karar sınıf kararından bağımsızdır.

### Hata cevapları

Hepsi `{"detail": "<Türkçe mesaj>"}` biçimindedir; mesaj doğrudan kullanıcıya gösterilebilir.

| Kod | Ne zaman | Örnek mesaj |
|---|---|---|
| `400` | Dosya boş | `Ses dosyası boş.` |
| `400` | Uzantı desteklenmiyor | `Desteklenmeyen dosya türü: '.txt'. ...` |
| `400` | Dosya bozuk / okunamıyor | `Ses dosyası okunamadı, dosya bozuk olabilir.` |
| `400` | Kayıt sessiz | `Kayıt sessiz; sınıflandırılacak ses bulunamadı.` |
| `400` | 10 MB'tan büyük | `Dosya çok büyük (en fazla 10 MB).` |
| `422` | `audio` alanı gönderilmedi | FastAPI'nin standart doğrulama hatası |
| `503` | Model dosyası sunucuda yok | `Model hazır değil: ...` |

## Testler

```bash
cd backend
python -m pytest -q
```
Model dosyası yoksa gerçek tahmin testi atlanır, hata testleri yine çalışır.
