"""Uyarı eşiği seçimi (İş Paketi 2 - Zeynep Sevim Özkök).

Siren ve cam kırılması için farklı eşikleri YALNIZCA val setinde dener ve
recall / yanlış alarm oranı / precision tablosunu yazdırır. Uygulama, ilgili
sınıfın olasılığı eşiğin üstündeyse uyarı verir.

Seçim gerekçesi:
  Val setinde siren için 0.40-0.85, cam kırılması için 0.30-0.85 aralığındaki
  bütün eşikler aynı sonucu verdi (recall 1.00, yanlış alarm ~%0). Cam
  kırılmasında 0.90'da recall 0.625'e düştüğü için aralığın kenarı (0.85)
  yerine ortasından, daha güvenli değerler seçildi:
      siren = 0.60, cam_kirilmasi = 0.50
  Val setinde yalnızca 8 cam kırılması kaydı olduğu için bu pay önemlidir.

Kullanım:
    python ml/evaluation/select_thresholds.py \
        --model-dir /content/drive/MyDrive/ses_modeller \
        --data-dir  /content/drive/MyDrive/cevresel_ses
"""
import argparse
import json
import os

import numpy as np

CHOSEN = {'siren': 0.60, 'cam_kirilmasi': 0.50}


def threshold_table(probs, y, class_id, thresholds):
    pos = (y == class_id)
    rows = []
    for t in thresholds:
        alert = probs[:, class_id] >= t
        tp = int((alert & pos).sum())
        fp = int((alert & ~pos).sum())
        rows.append({
            'threshold': round(float(t), 2),
            'recall': tp / max(int(pos.sum()), 1),
            'false_alarm': fp / max(int((~pos).sum()), 1),
            'precision': tp / max(int(alert.sum()), 1),
        })
    return rows


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--model-dir', required=True, help='val_probs.npy ve label_order.json burada')
    ap.add_argument('--data-dir', required=True, help='val etiketleri için cevresel_ses klasörü')
    args = ap.parse_args()

    with open(os.path.join(args.model_dir, 'label_order.json'), encoding='utf-8') as f:
        labels = json.load(f)['labels']
    probs = np.load(os.path.join(args.model_dir, 'val_probs.npy'))
    y_va = np.load(os.path.join(args.data_dir, 'features', 'logmel_val.npz'),
                   allow_pickle=True)['y'].astype('int64')

    grid = np.round(np.arange(0.10, 0.96, 0.05), 2)
    for name in CHOSEN:
        cid = labels.index(name)
        print(f'\n=== {name} (val pozitif: {(y_va == cid).sum()}) ===')
        print(' eşik  recall  yanlış_alarm  precision')
        for r in threshold_table(probs, y_va, cid, grid):
            print(f" {r['threshold']:.2f}   {r['recall']:.3f}    {r['false_alarm']:.4f}       {r['precision']:.3f}")

    out = os.path.join(args.model_dir, 'thresholds.json')
    with open(out, 'w') as f:
        json.dump(CHOSEN, f, indent=2)
    print('\nKaydedildi:', out, CHOSEN)


if __name__ == '__main__':
    main()
