"""Yüklenen ses dosyasını modele hazır girdiye çevirir.

Eğitimde kullanılan ön işleme AYNEN kullanılır: ml/preprocessing/preprocess.py
(mono, 22.050 Hz, 4 sn, tepe normalizasyonu) ve ml/preprocessing/features.py
(128 mel bantlı log-mel, şekil 128x173). Böylece eğitim ile uygulama arasında
fark oluşmaz.
"""
import os
import sys
import tempfile
from pathlib import Path

import numpy as np

# Repo kökünü yola ekle: backend/ içinden çalışırken `ml` paketi bulunabilsin.
REPO_ROOT = Path(__file__).resolve().parents[3]
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from ml.preprocessing.features import logmel  # noqa: E402
from ml.preprocessing.preprocess import fix_length, is_silent, load_audio, normalize  # noqa: E402

ALLOWED_EXTENSIONS = {'.wav', '.mp3', '.flac', '.ogg', '.m4a', '.aac'}
MAX_FILE_BYTES = 10 * 1024 * 1024  # 10 MB


class AudioError(ValueError):
    """Kullanıcıya gösterilecek, anlaşılır hata mesajı taşıyan ses hatası."""


def check_extension(filename):
    ext = Path(filename or '').suffix.lower()
    if ext not in ALLOWED_EXTENSIONS:
        raise AudioError(
            f"Desteklenmeyen dosya türü: '{ext or 'uzantısız'}'. "
            f"Desteklenenler: {', '.join(sorted(ALLOWED_EXTENSIONS))}")
    return ext


def preprocess_audio(file_bytes: bytes, filename: str = 'audio.wav') -> np.ndarray:
    """Ham dosya baytları -> log-mel spektrogram, şekil (128, 173), dB.

    preprocess.preprocess() ile aynı adımlar uygulanır; ek olarak boş, okunamayan
    ve sessiz kayıtlar anlaşılır bir AudioError ile reddedilir.
    """
    if not file_bytes:
        raise AudioError('Ses dosyası boş.')
    if len(file_bytes) > MAX_FILE_BYTES:
        raise AudioError(f'Dosya çok büyük (en fazla {MAX_FILE_BYTES // (1024 * 1024)} MB).')
    ext = check_extension(filename)

    # librosa bazı biçimleri (m4a/aac) yalnızca dosya yolundan okuyabildiği için geçici dosya.
    fd, tmp_path = tempfile.mkstemp(suffix=ext)
    try:
        with os.fdopen(fd, 'wb') as f:
            f.write(file_bytes)
        try:
            y = load_audio(tmp_path)
        except Exception as exc:  # bozuk dosya, eksik codec vb.
            hint = ' (m4a/aac için sunucuda ffmpeg kurulu olmalı)' if ext in {'.m4a', '.aac'} else ''
            raise AudioError(f'Ses dosyası okunamadı, dosya bozuk olabilir{hint}.') from exc
    finally:
        try:
            os.remove(tmp_path)
        except OSError:
            pass

    if y.size == 0:
        raise AudioError('Ses dosyası boş veya okunamadı.')
    if is_silent(y):
        raise AudioError('Kayıt sessiz; sınıflandırılacak ses bulunamadı.')

    y = normalize(fix_length(y)).astype(np.float32)
    return logmel(y)
