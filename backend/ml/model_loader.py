"""
backend/ml/model_loader.py
──────────────────────────
CNN modelini bir kez yükler ve uygulama boyunca paylaşır.
Model henüz eğitilmemişse placeholder döner.
"""

import numpy as np
from pathlib import Path
from PIL import Image
import io
import logging

logger = logging.getLogger(__name__)

# Global model referansı (singleton)
_model = None
_labels: list[str] = []


def load_model(model_path: str, labels: list[str]) -> None:
    """Uygulama başlangıcında çağrılır. Modeli global değişkene yükler."""
    global _model, _labels
    _labels = labels

    model_file = Path(model_path)
    if not model_file.exists():
        logger.warning(
            f"Model dosyası bulunamadı: '{model_path}'. "
            "Placeholder modu aktif — gerçek tahmin yapılamaz."
        )
        _model = None
        return

    try:
        import tensorflow as tf
        try:
            _model = tf.keras.models.load_model(model_path, compile=False)
            logger.info(f"✅ Model yüklendi: {model_path}")
        except AttributeError:
            import keras
            _model = keras.models.load_model(model_path, compile=False)
            logger.info(f"✅ Model yüklendi (keras): {model_path}")
    except Exception as e:
        logger.error(f"Model yüklenemedi: {e}")
        _model = None


def preprocess_image(image_bytes: bytes, target_size: tuple = (224, 224)) -> np.ndarray:
    """
    Ham görüntü byte'larını model girişine uygun NumPy dizisine dönüştürür.
    - 224x224 yeniden boyutlandırma
    - RGB dönüşümü
    - Kaggle'daki ImageDataGenerator(rescale=1./255) ile uyumlu olması için [0, 1] aralığına çevrilir.
    - Batch boyutu ekleme → (1, 224, 224, 3)
    """
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img = img.resize(target_size, Image.LANCZOS)
    arr = np.array(img, dtype=np.float32)
    arr = arr / 255.0  # [0, 255] aralığını [0, 1] aralığına çevir
    return np.expand_dims(arr, axis=0)  # (1, H, W, 3)


def predict(image_bytes: bytes) -> dict:
    """
    Görüntü byte'larını alır, sınıf tahminini döner.

    Returns:
        {
            "label": "tshirt",
            "confidence": 0.94,
            "all_scores": {"tshirt": 0.94, "ceket": 0.03, ...}
        }
    """
    if _model is None:
        # Model yüklü değil → test/geliştirme için sahte tahmin (Preprocess bypass edilir)
        logger.warning("Model yüklü değil, rastgele tahmin döndürülüyor.")
        scores = np.random.dirichlet(np.ones(len(_labels))).tolist()
    else:
        # Gerçek model için preprocessing
        img_tensor = preprocess_image(image_bytes)
        raw = _model.predict(img_tensor, verbose=0)
        scores = raw[0].tolist()

    label_scores = {lbl: float(f"{sc:.4f}") for lbl, sc in zip(_labels, scores)}
    best_label = max(label_scores, key=label_scores.get)

    return {
        "label":      best_label,
        "confidence": label_scores[best_label],
        "all_scores": label_scores,
    }
