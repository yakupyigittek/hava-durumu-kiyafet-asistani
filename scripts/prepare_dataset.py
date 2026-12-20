"""
Kıyafet Görsel Veri Seti Ön İşleme Scripti
============================================
Bu script, ham kıyafet görsellerini CNN modeli eğitimine hazırlamak için:
  1. Görselleri 224x224 piksel boyutuna yeniden boyutlandırır
  2. Geçersiz/bozuk görsel dosyalarını atlar
  3. Veri setini %80 train / %20 test olarak rastgele böler
  4. Sonuçları organize klasör yapısına kaydeder

Kullanım:
  python prepare_dataset.py --input_dir ./raw_data --output_dir ./dataset

Gereksinimler:
  pip install Pillow tqdm scikit-learn
"""

import os
import shutil
import argparse
import random
from pathlib import Path

from PIL import Image, UnidentifiedImageError
from tqdm import tqdm
from sklearn.model_selection import train_test_split

# ─────────────────────────────────────────────
# AYARLAR (Argüman verilmezse kullanılır)
# ─────────────────────────────────────────────
DEFAULT_INPUT_DIR  = "./raw_data"       # Ham görüntülerin bulunduğu kök klasör
DEFAULT_OUTPUT_DIR = "./dataset"        # İşlenmiş çıktının yazılacağı kök klasör
IMAGE_SIZE         = (224, 224)         # Hedef görüntü boyutu (genişlik, yükseklik)
TEST_RATIO         = 0.20               # Test setinin oranı
RANDOM_SEED        = 42                 # Yeniden üretilebilirlik için sabit tohum değeri
VALID_EXTENSIONS   = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tiff"}

# ─────────────────────────────────────────────
# YARDIMCI FONKSİYONLAR
# ─────────────────────────────────────────────

def is_valid_image(path: Path) -> bool:
    """Dosyanın gerçekten açılabilir bir görüntü olup olmadığını kontrol eder."""
    if path.suffix.lower() not in VALID_EXTENSIONS:
        return False
    try:
        with Image.open(path) as img:
            img.verify()   # Bozuk dosyaları tespit eder
        return True
    except (UnidentifiedImageError, Exception):
        return False


def resize_and_save(src_path: Path, dst_path: Path, size: tuple) -> bool:
    """
    Kaynaktaki görseli yeniden boyutlandırır ve hedefe kaydeder.
    RGB'ye dönüştürür (RGBA veya gri tonlamalı görseller için).
    Başarılı olursa True, hata oluşursa False döner.
    """
    try:
        dst_path.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(src_path) as img:
            img = img.convert("RGB")                      # Kanal sayısını 3'e sabitler
            img = img.resize(size, Image.LANCZOS)         # Yüksek kaliteli yeniden boyutlandırma
            img.save(dst_path, format="JPEG", quality=95)
        return True
    except Exception as e:
        print(f"\n  [UYARI] İşlenemedi: {src_path.name} → {e}")
        return False


def collect_class_images(input_dir: Path) -> dict:
    """
    input_dir altındaki her alt klasörü bir sınıf olarak kabul eder
    ve içindeki geçerli görüntü dosyalarını listeler.

    Beklenen klasör yapısı:
        raw_data/
            tshirt/
                img001.jpg
                img002.jpg
            pantolon/
                img003.jpg
            ...
    """
    class_images = {}
    class_dirs = [d for d in input_dir.iterdir() if d.is_dir()]

    if not class_dirs:
        raise ValueError(
            f"'{input_dir}' içinde sınıf klasörü bulunamadı.\n"
            "Klasör yapısı şöyle olmalı: raw_data/<sinif_adi>/<görüntüler>"
        )

    print(f"\n📂 {len(class_dirs)} sınıf klasörü bulundu:")
    for class_dir in sorted(class_dirs):
        images = [
            f for f in class_dir.iterdir()
            if f.is_file() and is_valid_image(f)
        ]
        if images:
            class_images[class_dir.name] = images
            print(f"   ✔ {class_dir.name:<20} → {len(images):4d} görüntü")
        else:
            print(f"   ✘ {class_dir.name:<20} → Geçerli görüntü yok, atlandı.")

    return class_images


def split_and_process(
    class_images: dict,
    output_dir: Path,
    size: tuple,
    test_ratio: float,
    seed: int
) -> dict:
    """
    Her sınıf için train/test bölmesi yapar ve görselleri işleyerek kaydeder.
    İstatistik özeti döner.
    """
    stats = {
        "train": {"total": 0, "by_class": {}},
        "test":  {"total": 0, "by_class": {}},
        "skipped": 0
    }

    for class_name, images in class_images.items():
        # Tek görüntülü sınıflar bölünemez
        if len(images) < 2:
            print(f"\n  [UYARI] '{class_name}' sınıfında yeterli görüntü yok (min 2), atlandı.")
            stats["skipped"] += len(images)
            continue

        train_imgs, test_imgs = train_test_split(
            images,
            test_size=test_ratio,
            random_state=seed,
            shuffle=True
        )

        stats["train"]["by_class"][class_name] = 0
        stats["test"]["by_class"][class_name]  = 0

        # ── Train setini kaydet ──────────────────────────────
        print(f"\n  ⏳ [{class_name}] train ({len(train_imgs)}) + test ({len(test_imgs)}) işleniyor...")
        for i, src in enumerate(tqdm(train_imgs, desc=f"  Train/{class_name}", leave=False)):
            dst = output_dir / "train" / class_name / f"{class_name}_{i:05d}.jpg"
            if resize_and_save(src, dst, size):
                stats["train"]["by_class"][class_name] += 1
                stats["train"]["total"] += 1
            else:
                stats["skipped"] += 1

        # ── Test setini kaydet ───────────────────────────────
        for i, src in enumerate(tqdm(test_imgs, desc=f"  Test/{class_name} ", leave=False)):
            dst = output_dir / "test" / class_name / f"{class_name}_{i:05d}.jpg"
            if resize_and_save(src, dst, size):
                stats["test"]["by_class"][class_name] += 1
                stats["test"]["total"] += 1
            else:
                stats["skipped"] += 1

    return stats


def print_summary(stats: dict, output_dir: Path, size: tuple):
    """İşlem sonucunu konsola yazdırır."""
    total = stats["train"]["total"] + stats["test"]["total"]
    print("\n" + "═" * 55)
    print("  ✅ VERİ SETİ HAZIRLANDII")
    print("═" * 55)
    print(f"  Görüntü boyutu  : {size[0]}x{size[1]} piksel")
    print(f"  Çıktı klasörü   : {output_dir.resolve()}")
    print(f"  Toplam işlenen  : {total} görüntü")
    print(f"  ├─ Train         : {stats['train']['total']} görüntü")
    print(f"  └─ Test          : {stats['test']['total']} görüntü")
    if stats["skipped"]:
        print(f"  ⚠ Atlanan       : {stats['skipped']} görüntü")
    print("\n  Sınıf bazlı dağılım:")
    print(f"  {'Sınıf':<22} {'Train':>8} {'Test':>8} {'Toplam':>8}")
    print("  " + "-" * 50)
    all_classes = set(stats["train"]["by_class"]) | set(stats["test"]["by_class"])
    for cls in sorted(all_classes):
        tr = stats["train"]["by_class"].get(cls, 0)
        te = stats["test"]["by_class"].get(cls, 0)
        print(f"  {cls:<22} {tr:>8} {te:>8} {tr+te:>8}")
    print("═" * 55 + "\n")


# ─────────────────────────────────────────────
# ANA FONKSIYON
# ─────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(
        description="Kıyafet görsellerini CNN eğitimine hazırlar (resize + train/test split)"
    )
    parser.add_argument(
        "--input_dir",
        type=str,
        default=DEFAULT_INPUT_DIR,
        help=f"Ham görüntülerin bulunduğu kök klasör (varsayılan: {DEFAULT_INPUT_DIR})"
    )
    parser.add_argument(
        "--output_dir",
        type=str,
        default=DEFAULT_OUTPUT_DIR,
        help=f"İşlenmiş veri setinin kaydedileceği klasör (varsayılan: {DEFAULT_OUTPUT_DIR})"
    )
    parser.add_argument(
        "--size",
        type=int,
        nargs=2,
        default=list(IMAGE_SIZE),
        metavar=("WIDTH", "HEIGHT"),
        help=f"Hedef görüntü boyutu (varsayılan: {IMAGE_SIZE[0]} {IMAGE_SIZE[1]})"
    )
    parser.add_argument(
        "--test_ratio",
        type=float,
        default=TEST_RATIO,
        help=f"Test seti oranı 0-1 arasında (varsayılan: {TEST_RATIO})"
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=RANDOM_SEED,
        help=f"Rastgelelik için tohum değeri (varsayılan: {RANDOM_SEED})"
    )
    args = parser.parse_args()

    input_dir  = Path(args.input_dir)
    output_dir = Path(args.output_dir)
    size       = tuple(args.size)

    # ── Doğrulamalar ─────────────────────────────────────
    if not input_dir.exists():
        raise FileNotFoundError(f"Girdi klasörü bulunamadı: '{input_dir}'")
    if not 0 < args.test_ratio < 1:
        raise ValueError("--test_ratio 0 ile 1 arasında olmalıdır (örn: 0.2)")

    print("=" * 55)
    print("  🧠 CNN Veri Seti Ön İşleme Scripti")
    print("=" * 55)
    print(f"  Girdi  : {input_dir.resolve()}")
    print(f"  Çıktı  : {output_dir.resolve()}")
    print(f"  Boyut  : {size[0]}x{size[1]}")
    print(f"  Bölme  : %{int((1-args.test_ratio)*100)} Train / %{int(args.test_ratio*100)} Test")
    print(f"  Tohum  : {args.seed}")

    # ── Mevcut çıktı klasörünü temizle (kullanıcı onayı ile) ──
    if output_dir.exists():
        answer = input(f"\n  ⚠  '{output_dir}' klasörü zaten mevcut. Üzerine yazılsın mı? [e/H]: ").strip().lower()
        if answer != "e":
            print("  İptal edildi.")
            return
        shutil.rmtree(output_dir)
        print("  Eski çıktı klasörü silindi.")

    # ── Ana işlem ────────────────────────────────────────
    class_images = collect_class_images(input_dir)
    stats = split_and_process(
        class_images,
        output_dir,
        size=size,
        test_ratio=args.test_ratio,
        seed=args.seed
    )
    print_summary(stats, output_dir, size)


if __name__ == "__main__":
    main()
