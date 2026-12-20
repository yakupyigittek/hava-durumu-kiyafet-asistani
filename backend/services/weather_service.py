"""
backend/services/weather_service.py
─────────────────────────────────────
OpenWeatherMap API'den anlık hava durumu çeker.
"""

import httpx
import logging
from typing import Optional

logger = logging.getLogger(__name__)

BASE_URL = "https://api.openweathermap.org/data/2.5/weather"


async def get_weather(lat: float, lon: float, api_key: str) -> dict:
    """
    Verilen koordinatlar için anlık hava durumunu çeker.

    Returns:
        {
            "temp": 22.5,          # Sıcaklık (°C)
            "feels_like": 21.3,    # Hissedilen sıcaklık
            "humidity": 65,        # Nem (%)
            "condition": "Clear",  # Ana durum (Clear, Rain, Clouds, Snow...)
            "description": "açık gökyüzü",
            "wind_speed": 3.5,     # Rüzgar hızı (m/s)
            "city": "Istanbul"
        }
    """
    if not api_key:
        logger.warning("OpenWeatherMap API anahtarı eksik, mock veri döndürülüyor.")
        return _mock_weather()

    params = {
        "lat": lat,
        "lon": lon,
        "appid": api_key,
        "units": "metric",   # Celsius
        "lang": "tr",        # Türkçe açıklama
    }

    async with httpx.AsyncClient(timeout=10.0) as client:
        response = await client.get(BASE_URL, params=params)
        response.raise_for_status()
        data = response.json()

    return {
        "temp":        data["main"]["temp"],
        "feels_like":  data["main"]["feels_like"],
        "humidity":    data["main"]["humidity"],
        "condition":   data["weather"][0]["main"],
        "description": data["weather"][0]["description"],
        "wind_speed":  data["wind"]["speed"],
        "city":        data.get("name", "Bilinmeyen Şehir"),
    }


def _mock_weather() -> dict:
    """API anahtarı yokken geliştirme ortamında kullanılır."""
    return {
        "temp":        22.0,
        "feels_like":  21.0,
        "humidity":    60,
        "condition":   "Clear",
        "description": "açık gökyüzü (mock)",
        "wind_speed":  2.5,
        "city":        "Test Şehri",
    }
