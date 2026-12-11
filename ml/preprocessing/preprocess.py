"""Ses ön işleme (İş Paketi 1 - Ecenur Çevik).

Bu dosya hem eğitim verisini hazırlarken hem de FastAPI /predict servisinde
AYNEN kullanılır. Parametreleri değiştirirseniz model yeniden eğitilmelidir.

Adımlar: mono -> 22.050 Hz -> 4 sn (kırp / sıfır doldur) -> tepe normalizasyonu
"""
import numpy as np
import librosa

SAMPLE_RATE = 22050
DURATION_S = 4.0
N_SAMPLES = int(SAMPLE_RATE * DURATION_S)  # 88200
SILENCE_PEAK = 1e-3  # bu değerin altındaki kayıt "sessiz" sayılır


def load_audio(source, sr=SAMPLE_RATE):
    """Dosya yolunu veya dosya nesnesini mono ve `sr` Hz olarak okur."""
    y, _ = librosa.load(source, sr=sr, mono=True)
    return y


def fix_length(y, n=N_SAMPLES):
    """Uzun kaydı baştan kırpar, kısa kaydı sonuna sıfır ekleyerek uzatır."""
    if len(y) >= n:
        return y[:n]
    return np.pad(y, (0, n - len(y)))


def is_silent(y, threshold=SILENCE_PEAK):
    return y.size == 0 or float(np.max(np.abs(y))) < threshold


def normalize(y, eps=1e-8):
    """Tepe genliği 1 olacak şekilde ölçekler; tamamen sessizse dokunmaz."""
    peak = float(np.max(np.abs(y))) if y.size else 0.0
    if peak < eps:
        return y
    return y / peak


def preprocess(source):
    """Ham ses -> modele girecek 4 sn'lik float32 dizi (88200 örnek).

    Boş dosyada ValueError fırlatır. Sessiz kayıt kontrolü için
    `is_silent(load_audio(...))` ayrıca kullanılabilir.
    """
    y = load_audio(source)
    if y.size == 0:
        raise ValueError("Ses dosyası boş veya okunamadı")
    return normalize(fix_length(y)).astype(np.float32)
