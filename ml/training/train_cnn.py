"""CNN modeli eğitimi (İş Paketi 2 - Zeynep Sevim Özkök).

Girdi: 128 mel bantlı log-mel spektrogram, şekil (128, 173). Bu öznitelikler
ml/preprocessing/features.py ile üretilmiştir; API da aynı fonksiyonu kullanır.

Yöntem:
  * Normalizasyon: yalnızca train setinin ortalama/std'si -> norm.json
    (API modelden önce aynı değerleri uygular.)
  * Sınıf ağırlıklandırma: 'balanced', kararlılık için en fazla 10.
    (cam_kirilmasi'nin ham ağırlığı 31.67'ydi; 24 eğitim kaydı var.)
  * Veri artırma: zaman kaydırma, Gauss gürültüsü, frekans ve zaman maskeleme.
    Siren, korna ve cam kırılmasına %80, diğer sınıflara %40 olasılıkla uygulanır.
  * Erken durdurma: en iyi model val makro F1'e göre seçilir (sabır 12 epoch).
  * Test seti burada KULLANILMAZ (bkz. ml/evaluation/evaluate.py).

Kullanım (Colab, GPU açık):
    python ml/training/train_cnn.py \
        --data-dir /content/drive/MyDrive/cevresel_ses \
        --out-dir  /content/drive/MyDrive/ses_modeller

Çıktılar (out-dir): cnn_best.keras, norm.json, label_order.json,
val_probs.npy, cnn_val_results.json

Elde edilen sonuç (val seti, 52. epoch): accuracy 0.9781, macro F1 0.9686,
cam_kirilmasi recall 1.00.
"""
import argparse
import json
import os

import numpy as np
import tensorflow as tf
from sklearn.metrics import accuracy_score, classification_report, f1_score
from sklearn.utils.class_weight import compute_class_weight
from tensorflow.keras import layers, models

H, W = 128, 173
RARE_CLASSES = ('siren', 'korna', 'cam_kirilmasi')
MAX_CLASS_WEIGHT = 10.0


def load_logmel(data_dir, split):
    d = np.load(os.path.join(data_dir, 'features', f'logmel_{split}.npz'), allow_pickle=True)
    return d['X'].astype('float32'), d['y'].astype('int64')


def build_model(num_classes):
    def block(x, filters):
        for _ in range(2):
            x = layers.Conv2D(filters, 3, padding='same', use_bias=False)(x)
            x = layers.BatchNormalization()(x)
            x = layers.ReLU()(x)
        x = layers.MaxPool2D(2)(x)
        return layers.Dropout(0.2)(x)

    inp = layers.Input((H, W, 1))
    x = block(inp, 32)
    x = block(x, 64)
    x = block(x, 128)
    x = block(x, 256)
    x = layers.GlobalAveragePooling2D()(x)
    x = layers.Dropout(0.4)(x)
    out = layers.Dense(num_classes, activation='softmax')(x)
    model = models.Model(inp, out)
    model.compile(optimizer=tf.keras.optimizers.Adam(1e-3),
                  loss='sparse_categorical_crossentropy', metrics=['accuracy'])
    return model


def make_augment(rare_ids):
    rare = tf.constant(rare_ids, dtype=tf.int64)

    def _mask(length, max_w, shape):
        w = tf.random.uniform([], 0, max_w, dtype=tf.int32)
        s = tf.random.uniform([], 0, length - w, dtype=tf.int32)
        m = tf.concat([tf.ones([s]), tf.zeros([w]), tf.ones([length - s - w])], 0)
        return tf.reshape(m, shape)

    def _aug(x):
        x = tf.roll(x, tf.random.uniform([], -25, 25, dtype=tf.int32), axis=1)  # zaman kaydırma
        x = x + tf.random.normal(tf.shape(x), stddev=0.05)                      # gürültü
        x = x * _mask(H, 16, [H, 1, 1])                                         # frekans maskesi
        x = x * _mask(W, 20, [1, W, 1])                                         # zaman maskesi
        return x

    def augment(x, y):
        p = tf.where(tf.reduce_any(tf.equal(y, rare)), 0.8, 0.4)
        x = tf.cond(tf.random.uniform([]) < p, lambda: _aug(x), lambda: x)
        return x, y

    return augment


class BestMacroF1(tf.keras.callbacks.Callback):
    """Her epoch sonunda val makro F1 hesaplar, en iyisini kaydeder, sabır dolunca durdurur."""

    def __init__(self, X_va, y_va, path, patience=12):
        super().__init__()
        self.X_va, self.y_va, self.path, self.patience = X_va, y_va, path, patience
        self.best, self.wait = -1.0, 0

    def on_epoch_end(self, epoch, logs=None):
        p = self.model.predict(self.X_va, verbose=0).argmax(1)
        f1 = f1_score(self.y_va, p, average='macro')
        if logs is not None:
            logs['val_macro_f1'] = f1
        if f1 > self.best:
            self.best, self.wait = f1, 0
            self.model.save(self.path)
            print(f'  -> yeni en iyi val makro F1: {f1:.4f} (kaydedildi)')
        else:
            self.wait += 1
            print(f'  val makro F1: {f1:.4f} (en iyi: {self.best:.4f}, bekleme {self.wait}/{self.patience})')
            if self.wait >= self.patience:
                print('Erken durdurma.')
                self.model.stop_training = True


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--data-dir', required=True)
    ap.add_argument('--out-dir', required=True)
    ap.add_argument('--epochs', type=int, default=80)
    ap.add_argument('--batch', type=int, default=32)
    ap.add_argument('--seed', type=int, default=42)
    args = ap.parse_args()
    os.makedirs(args.out_dir, exist_ok=True)
    tf.keras.utils.set_random_seed(args.seed)
    print('GPU:', tf.config.list_physical_devices('GPU'))

    with open(os.path.join(args.data_dir, 'metadata', 'label_order.json'), encoding='utf-8') as f:
        label_order = json.load(f)
    labels = label_order['labels']
    num = len(labels)

    X_tr, y_tr = load_logmel(args.data_dir, 'train')
    X_va, y_va = load_logmel(args.data_dir, 'val')

    mean, std = float(X_tr.mean()), float(X_tr.std())
    X_tr = ((X_tr - mean) / std)[..., None]
    X_va = ((X_va - mean) / std)[..., None]
    with open(os.path.join(args.out_dir, 'norm.json'), 'w') as f:
        json.dump({'mean': mean, 'std': std}, f)

    cw = compute_class_weight('balanced', classes=np.arange(num), y=y_tr)
    class_weight = {i: float(min(w, MAX_CLASS_WEIGHT)) for i, w in enumerate(cw)}
    print('Sınıf ağırlıkları:', {labels[i]: round(w, 2) for i, w in class_weight.items()})

    augment = make_augment([labels.index(c) for c in RARE_CLASSES])
    train_ds = (tf.data.Dataset.from_tensor_slices((X_tr, y_tr))
                .shuffle(len(X_tr), seed=args.seed)
                .map(augment, num_parallel_calls=tf.data.AUTOTUNE)
                .batch(args.batch).prefetch(tf.data.AUTOTUNE))

    model_path = os.path.join(args.out_dir, 'cnn_best.keras')
    model = build_model(num)
    model.fit(train_ds, validation_data=(X_va, y_va), epochs=args.epochs,
              class_weight=class_weight,
              callbacks=[BestMacroF1(X_va, y_va, model_path, patience=12),
                         tf.keras.callbacks.ReduceLROnPlateau(
                             monitor='val_loss', factor=0.5, patience=5, verbose=1)])

    best = tf.keras.models.load_model(model_path)
    probs_va = best.predict(X_va, verbose=0)
    p = probs_va.argmax(1)
    res = {'accuracy': round(accuracy_score(y_va, p), 4),
           'macro_f1': round(f1_score(y_va, p, average='macro'), 4)}
    print('CNN (val):', res)
    print(classification_report(y_va, p, labels=range(num), target_names=labels, zero_division=0))

    np.save(os.path.join(args.out_dir, 'val_probs.npy'), probs_va)
    with open(os.path.join(args.out_dir, 'cnn_val_results.json'), 'w') as f:
        json.dump(res, f, indent=2)
    with open(os.path.join(args.out_dir, 'label_order.json'), 'w', encoding='utf-8') as f:
        json.dump(label_order, f, ensure_ascii=False, indent=2)
    print('Kaydedildi:', sorted(os.listdir(args.out_dir)))


if __name__ == '__main__':
    main()
