"""Test setinde son ölçüm (İş Paketi 2 - Zeynep Sevim Özkök).

UYARI: Test seti yalnızca BİR KEZ, model ve eşikler kesinleştikten sonra
kullanılır. Bu sonuçlara bakılarak model ya da eşik değiştirilmez.

Ölçülenler: accuracy, makro F1, siren ve cam kırılması recall, eşikli uyarı
recall'u ve yanlış alarm oranı, karmaşıklık matrisi.

Kullanım:
    python ml/evaluation/evaluate.py \
        --model-dir /content/drive/MyDrive/ses_modeller \
        --data-dir  /content/drive/MyDrive/cevresel_ses

Elde edilen sonuç (test seti, 569 kayıt):
    accuracy 0.8682, macro F1 0.8811
    siren recall 0.7033, cam_kirilmasi recall 1.00 (8/8)
    siren uyarı recall 0.6703, yanlış alarm 0.0; cam uyarı recall 1.00, yanlış alarm 0.0
    En sık hatalar: siren -> insan (23), trafik -> insaat (25)
"""
import argparse
import json
import os

import numpy as np


def evaluate(model, X, y, labels, thresholds):
    """Modeli (X, y) üzerinde ölçer; sonuç sözlüğü, olasılıklar ve tahminleri döndürür."""
    from sklearn.metrics import accuracy_score, f1_score, recall_score

    probs = model.predict(X, verbose=0)
    pred = probs.argmax(1)
    res = {
        'accuracy': round(float(accuracy_score(y, pred)), 4),
        'macro_f1': round(float(f1_score(y, pred, average='macro')), 4),
    }
    for c in ('siren', 'cam_kirilmasi'):
        res[f'{c}_recall'] = round(float(recall_score(
            y, pred, labels=[labels.index(c)], average='macro', zero_division=0)), 4)
    for c, t in thresholds.items():
        i = labels.index(c)
        pos, alert = (y == i), probs[:, i] >= t
        res[f'{c}_alert_recall'] = round(float((alert & pos).sum() / max(pos.sum(), 1)), 4)
        res[f'{c}_false_alarm'] = round(float((alert & ~pos).sum() / max((~pos).sum(), 1)), 4)
    return res, probs, pred


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--model-dir', required=True)
    ap.add_argument('--data-dir', required=True)
    args = ap.parse_args()

    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    import tensorflow as tf
    from sklearn.metrics import ConfusionMatrixDisplay, classification_report, confusion_matrix

    md = args.model_dir
    with open(os.path.join(md, 'label_order.json'), encoding='utf-8') as f:
        label_order = json.load(f)
    labels = label_order['labels']
    with open(os.path.join(md, 'norm.json')) as f:
        norm = json.load(f)
    with open(os.path.join(md, 'thresholds.json')) as f:
        thresholds = json.load(f)
    model = tf.keras.models.load_model(os.path.join(md, 'cnn_best.keras'))

    te = np.load(os.path.join(args.data_dir, 'features', 'logmel_test.npz'), allow_pickle=True)
    X = ((te['X'].astype('float32') - norm['mean']) / norm['std'])[..., None]
    y = te['y'].astype('int64')

    res, _, pred = evaluate(model, X, y, labels, thresholds)
    print('TEST:', json.dumps(res, indent=2))
    print(classification_report(y, pred, labels=range(len(labels)), target_names=labels, zero_division=0))

    cm = confusion_matrix(y, pred, labels=range(len(labels)))
    fig, ax = plt.subplots(figsize=(7, 6))
    ConfusionMatrixDisplay(cm, display_labels=label_order['display_tr']).plot(
        ax=ax, cmap='Blues', xticks_rotation=45, colorbar=False)
    ax.set_title('CNN - Test seti karmaşıklık matrisi')
    plt.tight_layout()
    plt.savefig(os.path.join(md, 'confusion_matrix_test.png'), dpi=150)

    with open(os.path.join(md, 'test_results.json'), 'w') as f:
        json.dump(res, f, indent=2)
    print('Kaydedildi:', os.path.join(md, 'test_results.json'))


if __name__ == '__main__':
    main()
