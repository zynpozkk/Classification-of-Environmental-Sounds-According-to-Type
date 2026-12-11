"""ESC-50 + UrbanSound8K -> 6 sınıflı, ön işlenmiş veri seti (İş Paketi 1).

Kullanım (Colab):
    python build_dataset.py --esc50-dir /content/data/ESC-50-master \
        --us8k-dir /content/data/UrbanSound8K --out-dir /content/drive/MyDrive/cevresel_ses

Çıktılar (out-dir altında):
    metadata/metadata.csv        her kayıt: kaynak, özgün etiket, hedef sınıf, fold, split
    metadata/class_map.json      özgün etiket -> hedef sınıf eşleşme tablosu
    metadata/label_order.json    sınıf sırası (model çıktısındaki indeksler)
    metadata/errors.csv          okunamayan dosyalar (varsa)
    features/logmel_{train,val,test}.npz   X: (N,128,173) float16, y: (N,), ids: (N,)
    features/mfcc_{train,val,test}.npz     X: (N,80) float32 (RF/SVM için)
    wav/<sinif>/<id>.wav         (--save-wav verilirse) ön işlenmiş 4 sn'lik sesler
    report/dagilim.csv, report/dagilim.png, report/rapor.md
"""
import argparse
import json
import os
import sys

import numpy as np
import pandas as pd
from joblib import Parallel, delayed

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from preprocess import SAMPLE_RATE, fix_length, is_silent, load_audio, normalize  # noqa: E402
from features import logmel, mfcc_vector  # noqa: E402

# Sınıf sırası: modelin çıktı indeksleri bu sırayla eşleşir. DEĞİŞTİRMEYİN
# (değişirse model ve API de güncellenmeli).
LABELS = ["trafik", "siren", "korna", "insaat", "insan", "cam_kirilmasi"]
LABEL_NAMES_TR = ["Trafik", "Siren", "Korna", "İnşaat", "İnsan", "Cam kırılması"]

# Özgün etiket -> hedef sınıf. Trafik ve insan eşleşmeleri ekipçe
# gözden geçirilmeli (4. hafta raporu); gerekirse sadece burayı düzenleyin.
US8K_MAP = {
    "engine_idling": "trafik",
    "siren": "siren",
    "car_horn": "korna",
    "jackhammer": "insaat",
    "drilling": "insaat",
    "children_playing": "insan",
}
ESC50_MAP = {
    "engine": "trafik",
    "siren": "siren",
    "car_horn": "korna",
    "laughing": "insan",
    "coughing": "insan",
    "crying_baby": "insan",
    "sneezing": "insan",
    "glass_breaking": "cam_kirilmasi",
}

# Fold -> bölme. Hazır fold'lar kullanılır: aynı kaynak kaydın parçaları
# aynı fold'da kaldığından eğitim/test arasında veri sızıntısı olmaz.
US8K_SPLIT = {**{f: "train" for f in range(1, 9)}, 9: "val", 10: "test"}
ESC50_SPLIT = {1: "train", 2: "train", 3: "train", 4: "val", 5: "test"}


def collect(esc50_dir, us8k_dir):
    rows = []
    us = pd.read_csv(os.path.join(us8k_dir, "metadata", "UrbanSound8K.csv"))
    us = us.rename(columns={"class": "cls"})
    us = us[us["cls"].isin(US8K_MAP)]
    for r in us.itertuples():
        rows.append(dict(
            id=f"us8k_{os.path.splitext(r.slice_file_name)[0]}",
            source="UrbanSound8K",
            path=os.path.join(us8k_dir, "audio", f"fold{r.fold}", r.slice_file_name),
            orig_label=r.cls, label=US8K_MAP[r.cls], fold=int(r.fold),
            split=US8K_SPLIT[int(r.fold)],
        ))
    esc = pd.read_csv(os.path.join(esc50_dir, "meta", "esc50.csv"))
    esc = esc[esc["category"].isin(ESC50_MAP)]
    for r in esc.itertuples():
        rows.append(dict(
            id=f"esc50_{os.path.splitext(r.filename)[0]}",
            source="ESC-50",
            path=os.path.join(esc50_dir, "audio", r.filename),
            orig_label=r.category, label=ESC50_MAP[r.category], fold=int(r.fold),
            split=ESC50_SPLIT[int(r.fold)],
        ))
    df = pd.DataFrame(rows)
    df["label_idx"] = df["label"].map({l: i for i, l in enumerate(LABELS)})
    return df


def process_one(path, keep_wav=False):
    """Tek dosya: (log-mel, mfcc, ses, özgün süre, sessiz mi, hata)."""
    try:
        raw = load_audio(path)
        if raw.size == 0:
            return None, None, None, 0.0, True, "bos dosya"
        silent = is_silent(raw)
        y = normalize(fix_length(raw)).astype(np.float32)
        return logmel(y), mfcc_vector(y), (y if keep_wav else None), raw.size / SAMPLE_RATE, silent, ""
    except Exception as e:  # bozuk dosya
        return None, None, None, 0.0, False, f"{type(e).__name__}: {e}"


def _md(table):
    try:
        return table.to_markdown()
    except ImportError:  # tabulate yoksa
        return "``````\n" + table.to_string() + "\n``````"


def save_report(df, out):
    os.makedirs(os.path.join(out, "report"), exist_ok=True)
    tab = (df.groupby(["label", "split"]).size().unstack(fill_value=0)
             .reindex(index=LABELS, columns=["train", "val", "test"], fill_value=0))
    tab["toplam"] = tab.sum(axis=1)
    src = df.groupby(["label", "source"]).size().unstack(fill_value=0).reindex(LABELS, fill_value=0)
    full = tab.join(src)
    full.to_csv(os.path.join(out, "report", "dagilim.csv"))

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    ax = tab[["train", "val", "test"]].rename(index=dict(zip(LABELS, LABEL_NAMES_TR))).plot(
        kind="bar", stacked=True, figsize=(8, 4.5), color=["#4C72B0", "#DD8452", "#55A868"])
    ax.set_ylabel("Kayıt sayısı")
    ax.set_xlabel("")
    ax.set_title("Sınıf bazında örnek dağılımı (ESC-50 + UrbanSound8K)")
    plt.xticks(rotation=0)
    plt.tight_layout()
    plt.savefig(os.path.join(out, "report", "dagilim.png"), dpi=150)
    plt.close()

    lines = [
        "# Veri Dağılım Raporu", "",
        f"Toplam kayıt: {len(df)}  ",
        f"Ön işleme: mono, {SAMPLE_RATE} Hz, 4 sn, tepe normalizasyonu; log-mel 128 bant (128x173)", "",
        "## Sınıf / bölme dağılımı", "", _md(full), "",
        "## Eşleşme tablosu", "", "| Kaynak | Özgün etiket | Hedef sınıf |", "|---|---|---|",
        *[f"| UrbanSound8K | {k} | {v} |" for k, v in US8K_MAP.items()],
        *[f"| ESC-50 | {k} | {v} |" for k, v in ESC50_MAP.items()],
        "", f"Sessiz olarak işaretlenen kayıt: {int(df['silent'].sum())}",
        "", "En az örnekli sınıf: " + tab["toplam"].idxmin() +
        f" ({tab['toplam'].min()}) -> sınıf ağırlıklandırma / veri artırma gerekir.",
    ]
    with open(os.path.join(out, "report", "rapor.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    return full


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--esc50-dir", required=True)
    ap.add_argument("--us8k-dir", required=True)
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--save-wav", action="store_true", help="ön işlenmiş wav'ları da kaydet (~1 GB)")
    ap.add_argument("--jobs", type=int, default=-1)
    ap.add_argument("--limit", type=int, default=0, help="test için: sınıf başına en fazla N kayıt")
    a = ap.parse_args()

    df = collect(a.esc50_dir, a.us8k_dir)
    if a.limit:
        df = df.groupby("label", group_keys=False).head(a.limit).reset_index(drop=True)
    print(f"{len(df)} kayıt seçildi:\n{df['label'].value_counts().reindex(LABELS)}")

    try:
        from tqdm.auto import tqdm
        paths = tqdm(df["path"], desc="İşleniyor")
    except ImportError:
        paths = df["path"]
    res = Parallel(n_jobs=a.jobs)(delayed(process_one)(p, a.save_wav) for p in paths)

    df["orig_duration_s"] = [round(r[3], 3) for r in res]
    df["silent"] = [r[4] for r in res]
    df["error"] = [r[5] for r in res]
    ok = df["error"] == ""

    meta_dir = os.path.join(a.out_dir, "metadata")
    feat_dir = os.path.join(a.out_dir, "features")
    os.makedirs(meta_dir, exist_ok=True)
    os.makedirs(feat_dir, exist_ok=True)

    if (~ok).any():
        df[~ok].to_csv(os.path.join(meta_dir, "errors.csv"), index=False)
        print(f"UYARI: {int((~ok).sum())} dosya okunamadı -> metadata/errors.csv")

    good = df[ok].reset_index(drop=True)
    good_res = [r for r, k in zip(res, ok) if k]
    good.drop(columns=["error"]).to_csv(os.path.join(meta_dir, "metadata.csv"), index=False)
    with open(os.path.join(meta_dir, "class_map.json"), "w", encoding="utf-8") as f:
        json.dump({"UrbanSound8K": US8K_MAP, "ESC-50": ESC50_MAP}, f, ensure_ascii=False, indent=2)
    with open(os.path.join(meta_dir, "label_order.json"), "w", encoding="utf-8") as f:
        json.dump({"labels": LABELS, "display_tr": LABEL_NAMES_TR,
                   "critical": ["siren", "cam_kirilmasi"]}, f, ensure_ascii=False, indent=2)

    for split in ["train", "val", "test"]:
        idx = good.index[good["split"] == split].to_numpy()
        np.savez(os.path.join(feat_dir, f"logmel_{split}.npz"),
                 X=np.stack([good_res[i][0] for i in idx]).astype(np.float16),
                 y=good.loc[idx, "label_idx"].to_numpy(), ids=good.loc[idx, "id"].to_numpy())
        np.savez(os.path.join(feat_dir, f"mfcc_{split}.npz"),
                 X=np.stack([good_res[i][1] for i in idx]),
                 y=good.loc[idx, "label_idx"].to_numpy(), ids=good.loc[idx, "id"].to_numpy())
        print(f"{split}: {len(idx)} kayıt")

    if a.save_wav:
        import soundfile as sf
        for i, r in good.iterrows():
            d = os.path.join(a.out_dir, "wav", r["label"])
            os.makedirs(d, exist_ok=True)
            sf.write(os.path.join(d, r["id"] + ".wav"), good_res[i][2], SAMPLE_RATE, subtype="PCM_16")

    print(save_report(good, a.out_dir))
    print(f"\nBitti -> {a.out_dir}")


if __name__ == "__main__":
    main()
