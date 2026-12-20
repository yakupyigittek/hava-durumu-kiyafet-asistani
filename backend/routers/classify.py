"""
backend/routers/classify.py
────────────────────────────
Flutter'dan gelen kıyafet görselini alır,
CNN modeli ile sınıflandırır ve uygunluk analizini döner.

Endpoint:
  POST /api/v1/classify
"""

from fastapi import APIRouter, UploadFile, File, HTTPException, Depends, Form
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from typing import Optional
import logging

from config import get_settings, Settings
from ml import model_loader
from services import weather_service

router = APIRouter(prefix="/api/v1", tags=["Sınıflandırma"])
logger = logging.getLogger(__name__)

# ── Yanıt Modelleri ──────────────────────────────────────────────────────────

class ClassificationResult(BaseModel):
    """CNN tahmin sonucu"""
    label: str
    label_tr: str
    confidence: float
    all_scores: dict[str, float]


class OutfitSuitability(BaseModel):
    """Kural tabanlı uygunluk analizi sonucu"""
    is_suitable: bool
    reason: str
    recommendation: str
    temperature: Optional[float] = None
    weather_condition: Optional[str] = None


class ClassifyResponse(BaseModel):
    success: bool
    classification: ClassificationResult
    suitability: Optional[OutfitSuitability] = None
    user_id: Optional[str] = None


# ── Türkçe Etiket Eşlemesi ───────────────────────────────────────────────────
LABEL_TR = {
    "tshirt":       "Tişört",
    "gomlek":       "Gömlek",
    "pantolon":     "Pantolon",
    "esofman_alti": "Eşofman Altı",
    "ceket":        "Ceket",
    "sweatshirt":   "Sweatshirt",
    "elbise":       "Elbise",
    "top":          "Top",
    "sort":         "Şort",
    "kazak":        "Kazak",
    "mont":         "Mont",
    "yelek":        "Yelek",
}

# ── Kural Tabanlı Uygunluk Motoru ────────────────────────────────────────────

# Kıyafetin uygun olduğu sıcaklık aralıkları (°C cinsinden)
OUTFIT_TEMP_RULES: dict[str, tuple[float, float]] = {
    "tshirt":       (18.0, 40.0),  # 18 dereceden itibaren rahat giyilir
    "sort":         (20.0, 40.0),
    "top":          (20.0, 40.0),
    "elbise":       (15.0, 40.0),
    "gomlek":       (15.0, 35.0),
    "pantolon":     (0.0,  30.0),
    "esofman_alti": (-5.0, 22.0),
    "ceket":        (5.0,  20.0),
    "sweatshirt":   (5.0,  22.0),
    "kazak":        (-10.0, 18.0),
    "yelek":        (5.0,  20.0),
    "mont":         (-20.0, 15.0),
}

def analyze_suitability(label: str, temperature: float, condition: str) -> OutfitSuitability:
    """Kıyafet - hava durumu uygunluk kuralı."""
    # Eğer virgülle ayrılmış birden fazla etiket varsa ilkini (en baskın olanı) baz al
    primary_label = label.split(",")[0]
    min_temp, max_temp = OUTFIT_TEMP_RULES.get(primary_label, (0.0, 40.0))

    # Türkçe etiketleri virgülle birleştir ('Tişört ve Pantolon' gibi)
    labels = label.split(",")
    if len(labels) > 1:
        label_tr = " ve ".join([LABEL_TR.get(l, l) for l in labels])
    else:
        label_tr = LABEL_TR.get(label, label)

    is_suitable = min_temp <= temperature <= max_temp

    if is_suitable:
        reason = f"{temperature}°C hava için '{label_tr}' uygundur."
        recommendation = "✅ Bu kıyafeti rahatlıkla giyebilirsiniz!"
    elif temperature < min_temp:
        reason = f"Hava çok soğuk ({temperature}°C). '{label_tr}' yeterli koruma sağlamaz."
        recommendation = "🧥 Daha kalın bir kıyafet tercih edin (kazak, mont vb.)."
    else:
        reason = f"Hava çok sıcak ({temperature}°C). '{label_tr}' ile bunalabilirsiniz."
        recommendation = "😎 Daha ince bir kıyafet tercih edin (tişört, şort vb.)."

    return OutfitSuitability(
        is_suitable=is_suitable,
        reason=reason,
        recommendation=recommendation,
        temperature=temperature,
        weather_condition=condition,
    )


# ── Ana Endpoint ─────────────────────────────────────────────────────────────

@router.post(
    "/classify",
    response_model=ClassifyResponse,
    summary="Kıyafet Fotoğrafı Sınıflandır",
    description=(
        "Flutter'dan gelen kıyafet görselini CNN ile sınıflandırır. "
        "Enlem/boylam verilirse hava durumuna göre uygunluk analizi de yapar."
    ),
)
async def classify_outfit(
    file: UploadFile = File(..., description="Kıyafet görseli (jpg/png)"),
    lat: Optional[float] = Form(None, description="Kullanıcı enlemi"),
    lon: Optional[float] = Form(None, description="Kullanıcı boylamı"),
    user_id: Optional[str] = Form(None, description="Firebase UID (opsiyonel)"),
    settings: Settings = Depends(get_settings),
):
    # ── 1. Dosya Doğrulama ────────────────────────────────
    if file.content_type not in ("image/jpeg", "image/png", "image/webp"):
        raise HTTPException(
            status_code=415,
            detail="Desteklenmeyen dosya türü. JPEG, PNG veya WebP gönderin."
        )

    MAX_SIZE = 10 * 1024 * 1024  # 10 MB
    image_bytes = await file.read()
    if len(image_bytes) > MAX_SIZE:
        raise HTTPException(status_code=413, detail="Dosya boyutu 10MB'ı aşamaz.")

    # ── 2. CNN Sınıflandırma ──────────────────────────────
    try:
        prediction = model_loader.predict(image_bytes)
    except Exception as e:
        logger.error(f"Model tahmin hatası: {e}")
        raise HTTPException(status_code=500, detail=f"Model hatası: {str(e)}")

    # Etiketleri çevir (örnek: "tshirt,pantolon" -> "Tişört ve Pantolon")
    raw_labels = prediction["label"].split(",")
    if len(raw_labels) > 1:
        translated_label = " ve ".join([LABEL_TR.get(l, l) for l in raw_labels])
    else:
        translated_label = LABEL_TR.get(prediction["label"], prediction["label"])

    classification = ClassificationResult(
        label=prediction["label"],
        label_tr=translated_label,
        confidence=prediction["confidence"],
        all_scores=prediction["all_scores"],
    )

    # ── 3. Hava Durumu + Uygunluk Analizi (opsiyonel) ────
    suitability = None
    if lat is not None and lon is not None:
        try:
            weather = await weather_service.get_weather(
                lat=lat, lon=lon, api_key=settings.openweather_api_key
            )
            suitability = analyze_suitability(
                label=prediction["label"],
                temperature=weather["temp"],
                condition=weather["condition"],
            )
        except Exception as e:
            logger.warning(f"Hava durumu alınamadı: {e}")
            # Hava durumu hata versede sınıflandırma sonucu dön

    logger.info(
        f"Sınıflandırma: {classification.label} "
        f"(güven: {classification.confidence:.2%}) | user={user_id}"
    )

    return ClassifyResponse(
        success=True,
        classification=classification,
        suitability=suitability,
        user_id=user_id,
    )


# ── Özel Hava Durumu Endpoint'i ─────────────────────────────────────────────
@router.get("/weather", summary="Anlık Hava Durumu")
async def current_weather(
    lat: float,
    lon: float,
    settings: Settings = Depends(get_settings)
):
    try:
        weather = await weather_service.get_weather(lat, lon, settings.openweather_api_key)
        return weather
    except Exception as e:
        logger.error(f"Weather fetching fail: {e}")
        raise HTTPException(status_code=500, detail=str(e))


# ── Sağlık Kontrolü ──────────────────────────────────────

@router.get("/health", summary="API Sağlık Kontrolü")
async def health_check():
    """Flutter uygulaması sunucunun ayakta olup olmadığını buradan kontrol eder."""
    return {"status": "ok", "message": "Kıyafet Asistanı API çalışıyor 🚀"}
