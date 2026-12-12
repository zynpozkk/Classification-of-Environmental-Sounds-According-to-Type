"""CNN modelini yükler ve tahmin yapar.

Gerekli dosyalar (yollar ortam değişkenleriyle değiştirilebilir):
  MODEL_PATH       ml/models/cnn_best.onnx  (varsa; onnxruntime ile, TensorFlow gerekmez)
                   ml/models/cnn_best.keras (yoksa; TensorFlow ile)
                   Model dosyaları GitHub'a yüklenmez, Drive'dan kopyalanır.
  NORM_PATH        ml/configs/norm.json            (eğitimdeki train ortalama/std'si)
  THRESHOLDS_PATH  ml/configs/thresholds.json      (siren / cam kırılması uyarı eşikleri)
  LABELS_PATH      ml/data/metadata/label_order.json
"""
import json
import os
import threading
from functools import lru_cache
from pathlib import Path

import numpy as np

REPO_ROOT = Path(__file__).resolve().parents[3]

MODELS_DIR = REPO_ROOT / 'ml' / 'models'


def _default_model_path():
    onnx_path = MODELS_DIR / 'cnn_best.onnx'
    return onnx_path if onnx_path.is_file() else MODELS_DIR / 'cnn_best.keras'


MODEL_PATH = Path(os.getenv('MODEL_PATH', _default_model_path()))
NORM_PATH = Path(os.getenv('NORM_PATH', REPO_ROOT / 'ml' / 'configs' / 'norm.json'))
THRESHOLDS_PATH = Path(os.getenv('THRESHOLDS_PATH', REPO_ROOT / 'ml' / 'configs' / 'thresholds.json'))
LABELS_PATH = Path(os.getenv('LABELS_PATH', REPO_ROOT / 'ml' / 'data' / 'metadata' / 'label_order.json'))

# En yüksek olasılık bunun altındaysa model emin değildir -> "belirsiz".
# Model her sese 6 sınıftan birini verdiği için tanımadığı seslerde yanlış
# cevap vermesini önleyen bir tasarım kararıdır (test setine göre ayarlanmadı).
UNCERTAIN_THRESHOLD = float(os.getenv('UNCERTAIN_THRESHOLD', '0.5'))
UNCERTAIN_LABEL, UNCERTAIN_LABEL_TR = 'belirsiz', 'Belirsiz'


class ModelNotReady(RuntimeError):
    """Model ya da ayar dosyaları bulunamadı / yüklenemedi."""


def _read_json(path):
    if not Path(path).is_file():
        raise ModelNotReady(f'Dosya bulunamadı: {path}')
    with open(path, encoding='utf-8') as f:
        return json.load(f)


class ModelService:
    def __init__(self, model_path=MODEL_PATH, norm_path=NORM_PATH,
                 thresholds_path=THRESHOLDS_PATH, labels_path=LABELS_PATH):
        label_order = _read_json(labels_path)
        self.labels = label_order['labels']
        self.labels_tr = label_order.get('display_tr', self.labels)
        self.critical = label_order.get('critical', ['siren', 'cam_kirilmasi'])
        norm = _read_json(norm_path)
        self.mean, self.std = float(norm['mean']), float(norm['std'])
        self.thresholds = {k: float(v) for k, v in _read_json(thresholds_path).items()}

        model_path = Path(model_path)
        if not model_path.is_file():
            raise ModelNotReady(f'Model dosyası bulunamadı: {model_path}')
        if model_path.suffix == '.onnx':
            import onnxruntime as ort
            self._session = ort.InferenceSession(str(model_path), providers=['CPUExecutionProvider'])
            self._input_name = self._session.get_inputs()[0].name
            out_dim = int(self._session.get_outputs()[0].shape[-1])
            self._run = lambda x: self._session.run(None, {self._input_name: x})[0]
        else:
            import tensorflow as tf  # ağır import, yalnızca gerektiğinde
            self.model = tf.keras.models.load_model(model_path, compile=False)
            out_dim = int(self.model.output_shape[-1])
            self._run = lambda x: self.model.predict(x, verbose=0)
        self.backend = 'onnx' if model_path.suffix == '.onnx' else 'keras'
        if out_dim != len(self.labels):
            raise ModelNotReady(
                f'Model {out_dim} sınıf veriyor ama label_order.json {len(self.labels)} sınıf içeriyor.')
        self._lock = threading.Lock()

    def predict(self, features: np.ndarray) -> dict:
        """features: log-mel (128, 173) -> tahmin sözlüğü."""
        x = ((features.astype(np.float32) - self.mean) / self.std)[None, ..., None]
        with self._lock:
            probs = np.asarray(self._run(x))[0]

        top = int(np.argmax(probs))
        confidence = float(probs[top])
        uncertain = confidence < UNCERTAIN_THRESHOLD

        # Uyarı, sınıf kararından bağımsız olarak ilgili olasılık eşiği geçerse verilir.
        alerts = [c for c in self.critical
                  if c in self.thresholds and probs[self.labels.index(c)] >= self.thresholds[c]]
        alert_type = max(alerts, key=lambda c: probs[self.labels.index(c)]) if alerts else None

        return {
            'label': UNCERTAIN_LABEL if uncertain else self.labels[top],
            'label_tr': UNCERTAIN_LABEL_TR if uncertain else self.labels_tr[top],
            'confidence': round(confidence, 4),
            'is_uncertain': uncertain,
            'alert': alert_type is not None,
            'alert_type': alert_type,
            'probabilities': {l: round(float(p), 4) for l, p in zip(self.labels, probs)},
        }


_load_lock = threading.Lock()


@lru_cache(maxsize=1)
def _load():
    return ModelService()


def get_model_service() -> ModelService:
    """Modeli ilk çağrıda bir kez yükler, sonra aynı nesneyi döndürür."""
    with _load_lock:
        return _load()
