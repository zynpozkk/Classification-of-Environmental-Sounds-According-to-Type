"""Temel modeller: Random Forest ve SVM (İş Paketi 2 - Zeynep Sevim Özkök).

MFCC özet vektörleri (40 MFCC'nin ortalaması + std'si = 80 boyut) ile iki
karşılaştırma modeli eğitir ve doğrulama (val) setinde ölçer. Test seti
burada KULLANILMAZ.

Kullanım (Colab):
    python ml/training/train_baseline.py \
        --data-dir /content/drive/MyDrive/cevresel_ses \
        --out-dir  /content/drive/MyDrive/ses_modeller

Elde edilen sonuç (val seti):
    RandomForest  accuracy 0.8871  macro F1 0.7343
    SVM           accuracy 0.8798  macro F1 0.8051
"""
import argparse
import json
import os

import numpy as np
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, classification_report, f1_score
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.svm import SVC


def load_mfcc(data_dir, split):
    d = np.load(os.path.join(data_dir, 'features', f'mfcc_{split}.npz'), allow_pickle=True)
    X, y = d['X'], d['y']
    if X.ndim > 2:  # (N, 40, T) gelirse zaman boyunca özetle
        X = np.concatenate([X.mean(-1), X.std(-1)], axis=1)
    return X.astype(np.float32), y.astype(np.int64)


def build_models(seed=42):
    return {
        'RandomForest': RandomForestClassifier(
            n_estimators=300, class_weight='balanced', random_state=seed, n_jobs=-1),
        'SVM': make_pipeline(
            StandardScaler(), SVC(kernel='rbf', C=10, class_weight='balanced')),
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--data-dir', required=True, help='cevresel_ses klasörü (features/, metadata/)')
    ap.add_argument('--out-dir', required=True, help='sonuçların yazılacağı klasör')
    args = ap.parse_args()
    os.makedirs(args.out_dir, exist_ok=True)

    with open(os.path.join(args.data_dir, 'metadata', 'label_order.json'), encoding='utf-8') as f:
        labels = json.load(f)['labels']

    X_tr, y_tr = load_mfcc(args.data_dir, 'train')
    X_va, y_va = load_mfcc(args.data_dir, 'val')
    print('MFCC boyutları:', X_tr.shape, X_va.shape)

    results = {}
    for name, model in build_models().items():
        model.fit(X_tr, y_tr)
        p = model.predict(X_va)
        acc = accuracy_score(y_va, p)
        f1 = f1_score(y_va, p, average='macro')
        results[name] = {'accuracy': round(acc, 4), 'macro_f1': round(f1, 4)}
        print(f'\n=== {name} ===  Accuracy: {acc:.4f}  Macro F1: {f1:.4f}')
        print(classification_report(y_va, p, labels=range(len(labels)),
                                    target_names=labels, zero_division=0))

    out = os.path.join(args.out_dir, 'baseline_results.json')
    with open(out, 'w') as f:
        json.dump(results, f, indent=2)
    print('Kaydedildi:', out)


if __name__ == '__main__':
    main()
