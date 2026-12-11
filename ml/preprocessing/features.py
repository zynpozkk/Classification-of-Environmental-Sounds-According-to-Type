"""Öznitelik çıkarımı (İş Paketi 1 - Ecenur Çevik).

CNN girdisi: 128 mel bantlı log-mel spektrogram, şekil (128, 173).
Karşılaştırma modelleri (RF/SVM) için: 40 katsayılı MFCC özet vektörü.
API tarafı da aynı fonksiyonu çağırmalıdır.
"""
import numpy as np
import librosa

try:  # paket olarak (ml.preprocessing.features) ya da tek dosya olarak çalışsın
    from .preprocess import SAMPLE_RATE, preprocess
except ImportError:
    from preprocess import SAMPLE_RATE, preprocess

N_MELS = 128
N_FFT = 2048
HOP_LENGTH = 512
N_MFCC = 40


def logmel(y, sr=SAMPLE_RATE):
    """Ön işlenmiş sesten log-mel spektrogram, şekil (128, 173), dB."""
    S = librosa.feature.melspectrogram(
        y=y, sr=sr, n_fft=N_FFT, hop_length=HOP_LENGTH, n_mels=N_MELS
    )
    return librosa.power_to_db(S, ref=np.max).astype(np.float32)


def mfcc_vector(y, sr=SAMPLE_RATE):
    """40 MFCC'nin zaman üzerinden ortalaması ve std'si -> 80 boyutlu vektör."""
    m = librosa.feature.mfcc(
        y=y, sr=sr, n_mfcc=N_MFCC, n_fft=N_FFT, hop_length=HOP_LENGTH
    )
    return np.concatenate([m.mean(axis=1), m.std(axis=1)]).astype(np.float32)


def file_to_logmel(source):
    """API için kısayol: ses dosyası -> (128, 173) log-mel."""
    return logmel(preprocess(source))


def extract_features(audio):
    """Repo şablonundaki ad: ön işlenmiş ses -> log-mel (128, 173)."""
    return logmel(audio)
