"""
Fashion Product Images (Myntra) → Klasörlü Veri Seti Dönüştürücü
=================================================================
styles.csv dosyasındaki etiketleri okur,
görselleri 224x224 boyutuna getirir,
proje için gerekli kıyafet sınıflarını seçer ve
dataset/train ile dataset/test klasörlerine kaydeder.

Kullanım:
  python scripts/organize_myntra.py

Gereksinim:
  pip install Pillow tqdm scikit-learn pandas
"""

import pandas as pd
from pathlib import Path
from PIL import Image, UnidentifiedImageError
from tqdm import tqdm
from sklearn.model_selection import train_test_split
import shutil

# ─── AYARLAR ──────────────────────────────────────────
RAW_IMAGES_DIR = Path("./raw_data/images")
STYLES_CSV     = Path("./raw_data/myntradataset/styles.csv")
OUTPUT_DIR     = Path("./dataset")
IMAGE_SIZE     = (224, 224)
TEST_RATIO     = 0.20
RANDOM_SEED    = 42

# Projemiz için istenen articleType sınıfları (CNN etiketleri)
# Hava durumu kıyafet asistanı için kritik kategoriler:
TARGET_CLASSES = {
    "Tshirts":       "tshirt",
    "Shirts":        "gomlek",
    "Jeans":         "pantolon",
    "Track Pants":   "esofman_alti",
    "Jackets":       "ceket",
    "Sweatshirts":   "sweatshirt",
    "Dresses":       "elbise",
    "Tops":          "top",
    "Shorts":        "sort",
    "Trousers":      "pantolon",
    "Sweaters":      "kazak",
    "Coats":         "mont",
    "Kurtas":        "gomlek",
    "Waistcoat":     "yelek",
    "Innerwear":     None,    # None → atla
    "Socks":         None,
    "Sandals":       None,
    "Heels":         None,
    "Flip Flops":    None,
    "Sports Shoes":  None,
    "Casual Shoes":  None,
    "Formal Shoes":  None,
}
# ───────────────────────────────────────────────────────


def load_styles(csv_path: Path) -> pd.DataFrame:
    """styles.csv'yi okur, geçerli satırları döner."""
    df = pd.read_csv(csv_path, on_bad_lines="skip")
    print(f"  Toplam kayıt    : {len(df)}")
    print(f"  Sütunlar        : {list(df.columns)}")
    return df


def filter_classes(df: pd.DataFrame) -> pd.DataFrame:
    """Hedef sınıfları filtreler ve Türkçe etiket ekler."""
    valid = {k: v for k, v in TARGET_CLASSES.items() if v is not None}
    df = df[df["articleType"].isin(valid.keys())].copy()
    df["label"] = df["articleType"].map(valid)
    return df


def process_images(df: pd.DataFrame):
    """Görselleri yeniden boyutlandırır ve train/test olarak kaydeder."""
    stats = {"train": 0, "test": 0, "skipped": 0, "by_class": {}}

    records = []
    for _, row in df.iterrows():
        img_path = RAW_IMAGES_DIR / f"{row['id']}.jpg"
        if img_path.exists():
            records.append((img_path, row["label"]))

    print(f"\n  Eşleşen görüntü : {len(records)}")

    # Stratified split — her sınıftan orantılı al
    labels    = [r[1] for r in records]
    train_rec, test_rec = train_test_split(
        records, test_size=TEST_RATIO, random_state=RANDOM_SEED,
        stratify=labels
    )

    def save_batch(batch, split):
        counters = {}
        for src_path, label in tqdm(batch, desc=f"  {split:5s}", unit="img"):
            try:
                with Image.open(src_path) as img:
                    img = img.convert("RGB")
                    img = img.resize(IMAGE_SIZE, Image.LANCZOS)
                    idx = counters.get(label, 0)
                    dst = OUTPUT_DIR / split / label / f"{label}_{idx:05d}.jpg"
                    dst.parent.mkdir(parents=True, exist_ok=True)
                    img.save(dst, format="JPEG", quality=95)
                    counters[label] = idx + 1
                    stats[split] += 1
                    stats["by_class"].setdefault(label, {"train": 0, "test": 0})
                    stats["by_class"][label][split] += 1
            except (UnidentifiedImageError, Exception) as e:
                stats["skipped"] += 1

    save_batch(train_rec, "train")
    save_batch(test_rec,  "test")
    return stats


def print_summary(stats):
    total = stats["train"] + stats["test"]
    print("\n" + "═" * 56)
    print("  ✅ VERİ SETİ HAZIRLANDI")
    print("═" * 56)
    print(f"  Toplam kaydedilen : {total}")
    print(f"  ├─ Train           : {stats['train']}")
    print(f"  └─ Test            : {stats['test']}")
    if stats["skipped"]:
        print(f"  ⚠ Atlanan         : {stats['skipped']}")
    print(f"\n  {'Sınıf':<22} {'Train':>8} {'Test':>7} {'Top':>7}")
    print("  " + "-" * 46)
    for cls, cnts in sorted(stats["by_class"].items()):
        tr, te = cnts["train"], cnts["test"]
        print(f"  {cls:<22} {tr:>8} {te:>7} {tr+te:>7}")
    print("═" * 56)
    print(f"  📂 Çıktı: {OUTPUT_DIR.resolve()}\n")


def main():
    print("=" * 56)
    print("  🧠 Myntra Fashion Dataset → CNN Veri Seti")
    print("=" * 56)

    if not STYLES_CSV.exists():
        raise FileNotFoundError(f"CSV bulunamadı: {STYLES_CSV}")
    if not RAW_IMAGES_DIR.exists():
        raise FileNotFoundError(f"Görüntü klasörü bulunamadı: {RAW_IMAGES_DIR}")

    if OUTPUT_DIR.exists():
        ans = input(f"\n  ⚠  '{OUTPUT_DIR}' zaten var. Üzerine yazılsın mı? [e/H]: ").strip().lower()
        if ans != "e":
            print("  İptal.")
            return
        shutil.rmtree(OUTPUT_DIR)

    df = load_styles(STYLES_CSV)
    df = filter_classes(df)

    print(f"\n  Filtrelenmiş kayıt: {len(df)}")
    print(f"  Sınıf dağılımı:\n{df['label'].value_counts().to_string()}\n")

    stats = process_images(df)
    print_summary(stats)


if __name__ == "__main__":
    main()
