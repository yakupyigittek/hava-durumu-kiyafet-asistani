"""
scripts/zip_dataset_for_colab.py
─────────────────────────────────
dataset/ klasörünü Google Colab'a yüklemek için ZIP'ler.

Çalıştırma:
  python scripts/zip_dataset_for_colab.py

NOT: ZIP dosyası proje kökünde 'kiyafet_dataset.zip' olarak oluşturulur.
     Google Drive'a bu dosyayı yükle, sonra Colab'da yolu belirt.
"""

import zipfile
import os
from pathlib import Path

# Proje kökü (bu script scripts/ altında olduğu için bir üst dizin)
ROOT = Path(__file__).parent.parent
DATASET_DIR = ROOT / "dataset"
OUTPUT_ZIP  = ROOT / "kiyafet_dataset.zip"

def count_images(directory: Path) -> int:
    """Bir klasördeki toplam görsel sayısını döner."""
    extensions = {'.jpg', '.jpeg', '.png', '.webp', '.bmp'}
    return sum(1 for f in directory.rglob('*') if f.suffix.lower() in extensions)

def main():
    if not DATASET_DIR.exists():
        print(f"❌ Hata: '{DATASET_DIR}' klasörü bulunamadı!")
        return

    total = count_images(DATASET_DIR)
    print(f"📂 Dataset klasörü: {DATASET_DIR}")
    print(f"📊 Toplam görsel sayısı: {total}")
    print(f"📦 ZIP oluşturuluyor: {OUTPUT_ZIP}")
    print("   Bu işlem birkaç dakika sürebilir...\n")

    file_count = 0
    with zipfile.ZipFile(OUTPUT_ZIP, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for file_path in DATASET_DIR.rglob('*'):
            if file_path.is_file():
                arcname = file_path.relative_to(ROOT)
                zf.write(file_path, arcname)
                file_count += 1
                if file_count % 500 == 0:
                    print(f"   → {file_count}/{total} dosya eklendi...")

    size_mb = OUTPUT_ZIP.stat().st_size / (1024 * 1024)
    print(f"\n✅ Tamamlandı!")
    print(f"   Dosya: {OUTPUT_ZIP}")
    print(f"   Boyut: {size_mb:.1f} MB")
    print(f"   İçerik: {file_count} dosya")
    print(f"\n📤 Sonraki adım: Bu ZIP'i Google Drive'a yükle.")
    print(f"   Colab'daki DATASET_ZIP_PATH değişkenine yolu yaz.")

if __name__ == "__main__":
    main()
