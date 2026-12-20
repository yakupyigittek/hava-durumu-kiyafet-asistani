"""
backend/main.py
────────────────
FastAPI uygulamasının giriş noktası.

Çalıştırma:
  uvicorn main:app --reload --host 0.0.0.0 --port 8000

Swagger UI: http://localhost:8000/docs
ReDoc:      http://localhost:8000/redoc
"""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from config import get_settings
from ml import model_loader
from routers import classify, history

# ── Loglama ──────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)-8s | %(name)s: %(message)s",
    datefmt="%H:%M:%S",
)
# httpx logs full request URLs at INFO, including the OpenWeather API key query parameter.
logging.getLogger("httpx").setLevel(logging.WARNING)
logger = logging.getLogger("main")

# ── Uygulama Yaşam Döngüsü ────────────────────────────────────────────────────
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Uygulama başlarken modeli yükler, kapanırken temizlik yapar."""
    settings = get_settings()
    logger.info(f"🚀 {settings.app_name} v{settings.app_version} başlatılıyor...")

    # CNN modelini yükle (dosya yoksa placeholder modu)
    model_loader.load_model(settings.model_path, settings.labels_list)

    logger.info("✅ Uygulama hazır.")
    yield
    logger.info("👋 Uygulama kapatılıyor...")


# ── FastAPI App ───────────────────────────────────────────────────────────────
settings = get_settings()

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description=(
        "Hava durumu verisiyle kıyafet uygunluğu analizi yapan AI mikroservisi. "
        "Flutter mobil uygulamasıyla haberleşir."
    ),
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan,
)

# ── CORS (Flutter her platformdan ulaşabilsin) ────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Router'ları Kaydet ────────────────────────────────────────────────────────
app.include_router(classify.router)
app.include_router(history.router)

# ── Kök Endpoint ─────────────────────────────────────────────────────────────
@app.get("/", tags=["Root"])
async def root():
    return {
        "service": settings.app_name,
        "version": settings.app_version,
        "status":  "running",
        "docs":    "/docs",
    }


# ── Global Hata Yakalayıcı ────────────────────────────────────────────────────
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    logger.error(f"Beklenmeyen hata: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"success": False, "detail": "Sunucu iç hatası."},
    )
