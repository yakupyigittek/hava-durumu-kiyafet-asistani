# Kıyafet Veri Seti Ön İşleme Kılavuzu

## 1. Önerilen Kaggle Veri Setleri

| Öncelik | Veri Seti | Sınıflar | Kaggle ID |
|---------|-----------|----------|-----------|
| ⭐⭐⭐ | Clothing Dataset Full | 15 (T-shirt, Jeans, Jacket...) | `agrigorev/clothing-dataset-full` |
| ⭐⭐ | Fashion Product Images (Small) | 143 alt kategori | `paramaggarwal/fashion-product-images-small` |
| ⭐ | Fashion MNIST | 10 (Coat, T-shirt, Trouser...) | `zalando-research/fashionmnist` |

> **Tavsiye:** `agrigorev/clothing-dataset-full` → Gerçek fotoğraflar, proje sınıflarına tam uyum.

---

## 2. Kaggle'dan Veri Seti İndirme

```bash
# 1. Kaggle API kurulumu
pip install kaggle

# 2. Kaggle API token'ını ayarla (kaggle.com > Account > API > Create Token)
# İndirilen kaggle.json dosyasını şuraya koy:
#   Windows: C:\Users\<kullanicin>\.kaggle\kaggle.json

# 3. Veri setini indir
kaggle datasets download -d agrigorev/clothing-dataset-full -p ./raw_data --unzip
```

---

## 3. Beklenen Klasör Yapısı (Ham Veri)

Script çalışmadan önce verinin şu yapıda olması gerekir:

```
raw_data/
├── tshirt/
│   ├── img_001.jpg
│   └── img_002.jpg
├── pantolon/
│   ├── img_003.jpg
│   └── img_004.jpg
├── mont/
│   └── ...
└── elbise/
    └── ...
```

---

## 4. Gereksinimleri Kur

```bash
pip install Pillow tqdm scikit-learn
```

---

## 5. Scripti Çalıştır

### Temel Kullanım (Varsayılan Ayarlar)
```bash
python prepare_dataset.py
```

### Özel Parametrelerle
```bash
python prepare_dataset.py \
  --input_dir  ./raw_data \
  --output_dir ./dataset \
  --size       224 224 \
  --test_ratio 0.20 \
  --seed       42
```

---

## 6. Çıktı Klasör Yapısı

Script çalıştıktan sonra şu yapı oluşacak:

```
dataset/
├── train/
│   ├── tshirt/
│   │   ├── tshirt_00000.jpg  (224x224, RGB, JPG)
│   │   └── ...
│   ├── pantolon/
│   └── mont/
└── test/
    ├── tshirt/
    ├── pantolon/
    └── mont/
```

---

## 7. Örnek Script Çıktısı

```
═══════════════════════════════════════════════════════
  ✅ VERİ SETİ HAZIRLANDI
═══════════════════════════════════════════════════════
  Görüntü boyutu  : 224x224 piksel
  Toplam işlenen  : 5000 görüntü
  ├─ Train         : 4000 görüntü
  └─ Test          : 1000 görüntü

  Sınıf bazlı dağılım:
  Sınıf                     Train     Test   Toplam
  ──────────────────────────────────────────────────
  elbise                      640      160      800
  mont                        400      100      500
  pantolon                    800      200     1000
  tshirt                     2160      540     2700
═══════════════════════════════════════════════════════
```

---

## 8. Sonraki Adım: CNN Modeli Eğitimi

Hazırlanan `dataset/` klasörü direkt olarak aşağıdaki framework'lerle kullanılabilir:

```python
# TensorFlow / Keras
from tensorflow.keras.preprocessing.image import ImageDataGenerator

train_gen = ImageDataGenerator(rescale=1./255).flow_from_directory(
    'dataset/train', target_size=(224, 224), batch_size=32
)
test_gen = ImageDataGenerator(rescale=1./255).flow_from_directory(
    'dataset/test', target_size=(224, 224), batch_size=32
)

# PyTorch
from torchvision import datasets, transforms
train_dataset = datasets.ImageFolder('dataset/train', transform=transforms.Compose([
    transforms.Resize((224, 224)),
    transforms.ToTensor()
]))
```
