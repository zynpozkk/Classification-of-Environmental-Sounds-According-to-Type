"""Keras modelini ONNX biçimine çevirir (İş Paketi 2 - Zeynep Sevim Özkök).

API modeli onnxruntime ile çalıştırır; böylece sunucuda TensorFlow gerekmez.
(Windows'ta Akıllı Uygulama Denetimi TensorFlow DLL'lerini engelleyebiliyor,
ayrıca onnxruntime çok daha hafif.) Çıktılar Keras modeliyle aynıdır.

Kullanım (Colab):
    !pip install -q tf2onnx onnx onnxruntime
    python ml/training/export_onnx.py --model-dir /content/drive/MyDrive/ses_modeller
"""
import argparse
import os

import numpy as np


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--model-dir', required=True)
    args = ap.parse_args()

    import onnxruntime as ort
    import tensorflow as tf

    keras_path = os.path.join(args.model_dir, 'cnn_best.keras')
    onnx_path = os.path.join(args.model_dir, 'cnn_best.onnx')

    model = tf.keras.models.load_model(keras_path, compile=False)
    model.predict(np.zeros((1, 128, 173, 1), 'float32'), verbose=0)  # dışa aktarım için bir kez çağır
    model.export(onnx_path, format='onnx')

    sess = ort.InferenceSession(onnx_path, providers=['CPUExecutionProvider'])
    x = np.random.randn(8, 128, 173, 1).astype('float32')
    diff = float(np.abs(model.predict(x, verbose=0) - sess.run(None, {sess.get_inputs()[0].name: x})[0]).max())
    print(f'Kaydedildi: {onnx_path}  (Keras ile en büyük fark: {diff:.2e})')
    if diff > 1e-4:
        raise SystemExit('UYARI: ONNX çıktısı Keras çıktısından farklı!')


if __name__ == '__main__':
    main()
