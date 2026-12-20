"""
Fashion MNIST → Klasörlü Veri Seti Dönüştürücü
================================================
Kaggle indirmesine gerek yok!
tensorflow ya da torchvision üzerinden direkt indirir,
sonra her sınıfı ayrı bir klasöre PNG olarak kaydeder.

Çıktı yapısı:
  dataset/
    train/
      tshirt_top/  trouser/  pullover/  dress/  coat/
      sandal/      shirt/    sneaker/   bag/    ankle_boot/
    test/
      ...

Kullanım:
  python download_fashion_mnist.py

Gereksinim:
  pip install tensorflow pillow tqdm
"""

import os
from pathlib import Path
from tqdm import tqdm
from PIL import Image
import numpy as np

OUTPUT_DIR = Path("./dataset")

# Fashion MNIST sınıf etiketleri (Türkçe klasör adı → CNN uyumlu)
CLASS_NAMES = [
    "tshirt_top",   # 0
    "trouser",      # 1
    "pullover",     # 2
    "dress",        # 3
    "coat",         # 4
    "sandal",       # 5
    "shirt",        # 6
    "sneaker",      # 7
    "bag",          # 8
    "ankle_boot",   # 9
]

# Projeye uygun sınıflar (diğerlerini filtrele, None = hepsini al)
# Sadece giysi sınıflarını almak istersen:
KEEP_CLASSES = {"tshirt_top", "trouser", "pullover", "coat", "shirt", "dress"}


def save_split(images, labels, split_name: str):
    """NumPy dizilerini klasörlere PNG olarak kaydeder."""
    split_dir = OUTPUT_DIR / split_name
    print(f"\n  📁 '{split_name}' seti kaydediliyor ({len(images)} görüntü)...")

    # Sınıf klasörlerini oluştur
    for cls in CLASS_NAMES:
        if KEEP_CLASSES is None or cls in KEEP_CLASSES:
            (split_dir / cls).mkdir(parents=True, exist_ok=True)

    counters = {cls: 0 for cls in CLASS_NAMES}

    for img_array, label in tqdm(zip(images, labels), total=len(images), desc=f"  {split_name}"):
        cls_name = CLASS_NAMES[label]

        # Filtre uygula
        if KEEP_CLASSES is not None and cls_name not in KEEP_CLASSES:
            continue

        # 28x28 gri → 224x224 RGB
        img = Image.fromarray(img_array, mode="L")
        img = img.resize((224, 224), Image.LANCZOS)
        img = img.convert("RGB")

        # Kaydet
        idx = counters[cls_name]
        save_path = split_dir / cls_name / f"{cls_name}_{idx:05d}.jpg"
        img.save(save_path, format="JPEG", quality=95)
        counters[cls_name] += 1


def main():
    print("=" * 55)
    print("  Fashion MNIST → Klasörlü Veri Seti")
    print("=" * 55)
    print("  TensorFlow ile indiriliyor (~30MB)...")

    try:
        import tensorflow as tf
        (x_train, y_train), (x_test, y_test) = tf.keras.datasets.fashion_mnist.load_data()
    except ImportError:
        print("\n  TensorFlow bulunamadı. Torchvision deneniyor...")
        try:
            from torchvision.datasets import FashionMNIST
            import torchvision.transforms as transforms

            train_ds = FashionMNIST("./tmp_fmnist", train=True,  download=True)
            test_ds  = FashionMNIST("./tmp_fmnist", train=False, download=True)

            x_train = np.array([np.array(img) for img, _ in train_ds])
            y_train = np.array([lbl          for _, lbl in train_ds])
            x_test  = np.array([np.array(img) for img, _ in test_ds])
            y_test  = np.array([lbl          for _, lbl in test_ds])
        except ImportError:
            print("\n  ❌ Ne TensorFlow ne de PyTorch bulunamadı.")
            print("     Lütfen birini kurun:")
            print("     pip install tensorflow")
            print("     VEYA")
            print("     pip install torch torchvision")
            return

    print(f"  ✔ Train: {len(x_train)} görüntü | Test: {len(x_test)} görüntü")
    if KEEP_CLASSES:
        print(f"  ✔ Filtrelenen sınıflar: {sorted(KEEP_CLASSES)}")

    save_split(x_train, y_train, "train")
    save_split(x_test,  y_test,  "test")

    print("\n" + "═" * 55)
    print("  ✅ VERİ SETİ HAZIRLANDI")
    print(f"  📂 Çıktı: {OUTPUT_DIR.resolve()}")
    print("═" * 55)
    print("\n  Sınıflar:")
    for cls in sorted(KEEP_CLASSES or set(CLASS_NAMES)):
        train_count = len(list((OUTPUT_DIR / "train" / cls).glob("*.jpg")))
        test_count  = len(list((OUTPUT_DIR / "test"  / cls).glob("*.jpg")))
        print(f"    {cls:<20} train={train_count:5d}  test={test_count:4d}")


if __name__ == "__main__":
    main()
