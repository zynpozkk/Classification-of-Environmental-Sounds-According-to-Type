import io
import wave

import numpy as np
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.services.model_service import MODEL_PATH, NORM_PATH

client = TestClient(app)
model_ready = MODEL_PATH.is_file() and NORM_PATH.is_file()


def make_wav(seconds=2.0, sr=22050, freq=880.0, amplitude=0.5):
    t = np.linspace(0, seconds, int(sr * seconds), endpoint=False)
    y = (amplitude * np.sin(2 * np.pi * freq * t) * 32767).astype(np.int16)
    buf = io.BytesIO()
    with wave.open(buf, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(y.tobytes())
    return buf.getvalue()


def post(name, data, content_type='audio/wav'):
    return client.post('/predict/', files={'audio': (name, data, content_type)})


def test_empty_file_returns_400():
    r = post('bos.wav', b'')
    assert r.status_code == 400
    assert 'boş' in r.json()['detail']


def test_unsupported_extension_returns_400():
    r = post('not.txt', b'merhaba', 'text/plain')
    assert r.status_code == 400
    assert 'Desteklenmeyen' in r.json()['detail']


def test_corrupt_file_returns_400():
    r = post('bozuk.wav', b'RIFF\x00\x00bu bir ses dosyasi degil' * 10)
    assert r.status_code == 400
    assert 'okunamadı' in r.json()['detail']


def test_silent_file_returns_400():
    r = post('sessiz.wav', make_wav(amplitude=0.0))
    assert r.status_code == 400
    assert 'sessiz' in r.json()['detail']


@pytest.mark.skipif(not model_ready, reason='model dosyası (cnn_best.onnx/.keras) veya ml/configs/norm.json yok')
def test_valid_wav_returns_prediction():
    r = post('ton.wav', make_wav())
    assert r.status_code == 200, r.text
    body = r.json()
    for key in ('label', 'confidence', 'label_tr', 'is_uncertain', 'alert',
                'alert_type', 'probabilities', 'processing_ms'):
        assert key in body
    assert 0.0 <= body['confidence'] <= 1.0
    assert len(body['probabilities']) == 6
    assert abs(sum(body['probabilities'].values()) - 1.0) < 1e-2
