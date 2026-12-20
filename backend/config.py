"""
backend/config.py
─────────────────
Uygulama genelinde kullanılan ayarlar.
.env dosyasından otomatik yüklenir.
"""

from pydantic_settings import BaseSettings
from functools import lru_cache
from typing import List


class Settings(BaseSettings):
    # Genel
    app_name: str = "HavaDurumuKiyafetAsistani"
    app_version: str = "1.0.0"
    debug: bool = True

    # Server
    host: str = "0.0.0.0"
    port: int = 8000

    # Model
    model_path: str = "models/kiyafet_model.keras"
    class_labels: str = "ceket,elbise,esofman_alti,gomlek,kazak,pantolon,sort,sweatshirt,top,tshirt,yelek"

    # OpenWeatherMap
    openweather_api_key: str = ""
    openweather_base_url: str = "https://api.openweathermap.org/data/2.5"

    # CORS
    allowed_origins: str = "*"

    @property
    def labels_list(self) -> List[str]:
        return [lbl.strip() for lbl in self.class_labels.split(",")]

    @property
    def origins_list(self) -> List[str]:
        if self.allowed_origins == "*":
            return ["*"]
        return [o.strip() for o in self.allowed_origins.split(",")]

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


@lru_cache()
def get_settings() -> Settings:
    return Settings()
