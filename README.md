# Hava Durumu Kıyafet Asistanı

Hava durumuna göre kıyafet seçimine yardımcı olan Flutter mobil uygulaması. Kullanıcı bir kıyafet fotoğrafı seçer veya çeker; Kaggle'da eğitilmiş CNN modeli kıyafeti sınıflandırır. Uygulama konumdan alınan hava durumu bilgisiyle kıyafetin mevcut sıcaklığa uygun olup olmadığını açıklar.

## Ekran Görüntüleri

| Giriş | Ana ekran ve kombin geçmişi | Kıyafet analizi |
|---|---|---|
| ![Giriş ekranı](screenshots/Screenshot_1797768218.png) | ![Ana ekran](screenshots/Screenshot_1797768413.png) | ![Analiz sonucu](screenshots/Screenshot_1797771873.png) |

## Özellikler

- Kamera veya galeriden kıyafet fotoğrafı seçme
- Kıyafeti TensorFlow/Keras CNN modeliyle sınıflandırma ve tahmin güvenini gösterme
- GPS koordinatlarına göre güncel hava durumunu alma
- Sıcaklık ve kıyafet türüne göre giyilebilirlik önerisi sunma
- Firebase ile e-posta/Google kimlik doğrulama ve kombin geçmişini saklama

## Nasıl Çalışır?

1. Flutter uygulaması fotoğrafı ve varsa konum koordinatlarını FastAPI servisine gönderir.
2. Backend, fotoğrafı eğitilmiş Keras modeliyle sınıflandırır.
3. Koordinatlar gönderilmişse OpenWeatherMap'ten hava durumu alınır.
4. Kural tabanlı uygunluk analizi sonucu ve öneri mobil uygulamaya döner.
5. Kullanıcı hesabı ve kombin geçmişi Firebase servisleriyle yönetilir.

## Teknolojiler

| Katman | Teknolojiler |
|---|---|
| Mobil uygulama | Flutter, Dart, Provider |
| Backend API | Python, FastAPI, Pydantic |
| Görüntü sınıflandırma | TensorFlow, Keras, CNN, Pillow, NumPy |
| Hava durumu ve konum | OpenWeatherMap API, Geolocator |
| Kullanıcı ve geçmiş | Firebase Authentication, Cloud Firestore, Firebase Storage |
| Eğitim | Kaggle Notebook, TensorFlow/Keras |

Model eğitim not defterleri: [kaggle_train_model.ipynb](kaggle_train_model.ipynb) ve [colab_train_model.ipynb](colab_train_model.ipynb). Eğitilmiş model dosyaları `backend/models/` altındadır. Ham eğitim/test görüntüleri veri kaynağının lisans koşulları ve boyutları nedeniyle bu depoya eklenmemiştir; veri setini kullanmadan önce kendi Kaggle kaynağınızın lisansını kontrol edin.

## Kurulum

### Gereksinimler

- Flutter SDK ve Dart
- Python ve `pip`
- Firebase CLI ve FlutterFire CLI
- OpenWeatherMap API anahtarı

### 1. Backend

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```

`backend/.env` dosyasında `OPENWEATHER_API_KEY` değerini kendi anahtarınızla doldurun. Anahtarı kaynak koda veya Git'e eklemeyin. Ardından backend klasöründeyken:

```powershell
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

API dokümantasyonu `http://localhost:8000/docs` adresinde açılır. Anahtar tanımlanmadığında backend geliştirme amacıyla örnek hava durumu verisi döndürür.

### 2. Firebase ve mobil uygulama

Kendi Firebase projenizi oluşturun; Authentication sağlayıcılarını (e-posta/şifre ve Google), Cloud Firestore'u ve Storage'ı etkinleştirin. Firebase CLI ile giriş yaptıktan sonra:

```powershell
cd mobile
Copy-Item .env.example .env
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
flutter pub get
flutter run
```

`flutterfire configure`, Firebase yapılandırma dosyalarını yerel ortamda oluşturur. Bu dosyalar özellikle Git'e eklenmez; Firebase API anahtarlarını public depoda tutmayın.

`mobile/.env` içindeki `API_BASE_URL` değerini backend adresinize göre ayarlayın:

| Çalıştırma ortamı | Örnek adres |
|---|---|
| Android emülatör | `http://10.0.2.2:8000` |
| iOS simülatör | `http://127.0.0.1:8000` |
| Fiziksel cihaz | `http://<bilgisayarinizin-yerel-ip-adresi>:8000` |
| Yayındaki sunucu | `https://<api-alan-adiniz>` |

## Güvenlik Notları

- `.env` dosyaları ve Firebase tarafından oluşturulan proje yapılandırmaları depoya eklenmez.
- OpenWeatherMap anahtarını yalnızca backend ortamında kullanın.
- Daha önce başka bir yerde paylaşılmış bir anahtarı silmek, onu geçersiz kılmaz. Açığa çıkmış anahtarları sağlayıcı konsolundan yenileyin ve kullanım kısıtlamaları tanımlayın.
