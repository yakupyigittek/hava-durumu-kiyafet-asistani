# Hava Durumu Kıyafet Asistanı — Flutter (Mobile)

Hava durumuna göre kıyafet uygunluğu analizi yapan mobil uygulama.

## ⚙️ Mimari

**ML modeli Flutter'a gömülü DEĞİLDİR.** Sınıflandırma işlemi tamamen backend sunucusunda gerçekleştirilir:

```
[Flutter Mobil Uygulaması]
       │
       │  1. Kullanıcı kıyafet fotoğrafı seçer
       │  2. Fotoğraf + GPS konumu multipart/form-data olarak gönderilir
       │         POST /api/v1/classify
       ▼
[FastAPI Backend — Python]
       │
       ├── ml/model_loader.py  → Keras CNN modeli yükler & çalıştırır
       ├── services/weather_service.py → OpenWeatherMap'ten hava verisi alır
       └── routers/classify.py → Sınıflandırma + uygunluk analizi döner
       │
       ▼
[Flutter] ← JSON yanıtı (etiket, güven skoru, uygunluk analizi)
```

## 🚀 Kurulum

### 1. Bağımlılıkları Yükle
```bash
flutter pub get
```

### 2. `.env` Dosyasını Düzenle
`mobile/.env` içindeki `API_BASE_URL`'i ortamınıza göre ayarlayın:

| Ortam | URL |
|-------|-----|
| Android Emülatör | `http://10.0.2.2:8000` |
| Gerçek Cihaz (aynı ağ) | `http://192.168.x.x:8000` |
| Production | `https://api.sunucu-adresi.com` |

### 3. Backend'i Başlat
```bash
cd ../backend
venv\Scripts\activate
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### 4. Uygulamayı Çalıştır
```bash
flutter run
```

## 📦 Kullanılan Paketler

| Paket | Amaç |
|-------|------|
| `dio` | HTTP iletişimi (multipart/form-data desteği) |
| `flutter_dotenv` | `.env` dosyasından API URL okuma |
| `image_picker` | Kamera / galeri erişimi |
| `geolocator` | GPS konum |
| `provider` | State yönetimi |
| `firebase_auth` | Kimlik doğrulama |
| `cloud_firestore` | Kombin geçmişi |
| `firebase_storage` | Görsel depolama |
