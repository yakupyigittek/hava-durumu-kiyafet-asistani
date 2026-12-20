// mobile/lib/services/api_service.dart
// ──────────────────────────────────────────────────────────────────────────
// Flutter → FastAPI iletişim katmanı.
//
// Ana işlev: Kullanıcının seçtiği kıyafet görselini + konum bilgisini
// FastAPI'nin /api/v1/classify endpoint'ine multipart/form-data olarak gönderir.
//
// ⚠️ MİMARİ: ML modeli Flutter'a gömülü DEĞİLDİR.
// Sınıflandırma işlemi tamamen backend sunucusunda (Python/FastAPI + Keras CNN)
// gerçekleştirilir. Bu servis sadece HTTP iletişim köprüsüdür.
//
// Bağımlılık: dio paketi (multipart/form-data için http paketinden daha uygun)

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// ─── Veri Modelleri ───────────────────────────────────────────────────────────

class ClassificationResult {
  final String label;
  final String labelTr;
  final double confidence;
  final Map<String, double> allScores;

  const ClassificationResult({
    required this.label,
    required this.labelTr,
    required this.confidence,
    required this.allScores,
  });

  factory ClassificationResult.fromJson(Map<String, dynamic> json) {
    return ClassificationResult(
      label:      json['label'] as String,
      labelTr:    json['label_tr'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      allScores:  Map<String, double>.from(
        (json['all_scores'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
    );
  }
}

class SuitabilityResult {
  final bool isSuitable;
  final String reason;
  final String recommendation;
  final double? temperature;
  final String? weatherCondition;

  const SuitabilityResult({
    required this.isSuitable,
    required this.reason,
    required this.recommendation,
    this.temperature,
    this.weatherCondition,
  });

  factory SuitabilityResult.fromJson(Map<String, dynamic> json) {
    return SuitabilityResult(
      isSuitable:       json['is_suitable'] as bool,
      reason:           json['reason'] as String,
      recommendation:   json['recommendation'] as String,
      temperature:      (json['temperature'] as num?)?.toDouble(),
      weatherCondition: json['weather_condition'] as String?,
    );
  }
}

class OutfitAnalysisResponse {
  final bool success;
  final ClassificationResult classification;
  final SuitabilityResult? suitability;

  const OutfitAnalysisResponse({
    required this.success,
    required this.classification,
    this.suitability,
  });

  factory OutfitAnalysisResponse.fromJson(Map<String, dynamic> json) {
    return OutfitAnalysisResponse(
      success:        json['success'] as bool,
      classification: ClassificationResult.fromJson(
                        json['classification'] as Map<String, dynamic>),
      suitability:    json['suitability'] != null
                        ? SuitabilityResult.fromJson(
                            json['suitability'] as Map<String, dynamic>)
                        : null,
    );
  }
}

// ─── API Servisi ──────────────────────────────────────────────────────────────

class ApiService {
  /// Backend URL'i .env dosyasındaki API_BASE_URL değişkeninden okunur.
  /// Android emülatör: http://10.0.2.2:8000
  /// Gerçek cihaz    : http://<bilgisayarın-lokal-ip>:8000
  /// Production       : https://api.kiyafetasistani.com  (örnek)
  static String get _baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:8000';


  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );

    // İstek/yanıt logları (sadece debug modda)
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (obj) => debugPrint('[API] $obj'),
      ));
    }
  }

  // ─── Sunucu Sağlık Kontrolü ─────────────────────────────────────────────
  Future<bool> isServerAlive() async {
    try {
      final response = await _dio.get('/api/v1/health');
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ─── Hava Durumu Getir ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> getWeather(double lat, double lon) async {
    try {
      final response = await _dio.get(
        '/api/v1/weather',
        queryParameters: {'lat': lat, 'lon': lon},
      );
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      throw ApiException(statusCode: response.statusCode ?? 500, message: 'Hava durumu alınamadı');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ─── Kıyafet Sınıflandırma (Ana İstek) ──────────────────────────────────
  ///
  /// [imageFile]  : Kullanıcının seçtiği görsel (kamera veya galeri)
  /// [userId]     : Firebase UID (Firestore kaydı için)
  /// [latitude]   : Kullanıcının enlemi (opsiyonel, uygunluk analizi için)
  /// [longitude]  : Kullanıcının boylamı (opsiyonel)
  ///
  Future<OutfitAnalysisResponse> classifyOutfit({
    required File imageFile,
    String? userId,
    double? latitude,
    double? longitude,
  }) async {
    // multipart/form-data hazırla
    final formData = FormData.fromMap({
      // Görsel dosyası
      'file': await MultipartFile.fromFile(
        imageFile.path,
        filename: 'outfit.jpg',
        // MIME tipi otomatik belirlenir
      ),
      // Opsiyonel alanlar
      if (userId   != null) 'user_id': userId,
      if (latitude  != null) 'lat': latitude.toString(),
      if (longitude != null) 'lon': longitude.toString(),
    });

    try {
      final response = await _dio.post(
        '/api/v1/classify',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
        ),
      );

      if (response.statusCode == 200) {
        return OutfitAnalysisResponse.fromJson(
          response.data as Map<String, dynamic>,
        );
      } else {
        throw ApiException(
          statusCode: response.statusCode ?? 0,
          message: 'Beklenmeyen yanıt: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ─── Hata Yönetimi ──────────────────────────────────────────────────────
  ApiException _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          statusCode: 408,
          message: 'Sunucu yanıt vermiyor. İnternet bağlantınızı kontrol edin.',
        );
      case DioExceptionType.connectionError:
        return ApiException(
          statusCode: 503,
          message: 'Sunucuya bağlanılamadı. Uygulama çevrimdışı modda çalışıyor.',
        );
      case DioExceptionType.badResponse:
        final data = e.response?.data;
        final message = (data is Map) ? data['detail'] ?? 'Sunucu hatası' : 'Sunucu hatası';
        return ApiException(
          statusCode: e.response?.statusCode ?? 500,
          message: message.toString(),
        );
      default:
        return ApiException(statusCode: 0, message: 'Bilinmeyen hata: ${e.message}');
    }
  }
}

// ─── Özel Hata Sınıfı ────────────────────────────────────────────────────────
class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException({required this.statusCode, required this.message});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
