// mobile/lib/providers/outfit_provider.dart
// ──────────────────────────────────────────
// Kıyafet analiz akışını yönetir:
//   1. Görsel seç (kamera/galeri)
//   2. FastAPI'ye gönder
//   3. Sonucu Firebase'e kaydet
//   4. UI'ı güncelle

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../services/api_service.dart';
import '../services/firestore_service.dart';

enum AnalysisState { idle, pickingImage, analyzing, saving, done, error }

class OutfitProvider extends ChangeNotifier {
  final _api       = ApiService();
  final _firestore = FirestoreService();
  final _picker   = ImagePicker();

  AnalysisState           _state  = AnalysisState.idle;
  File?                  _image;
  OutfitAnalysisResponse? _result;
  String?                _errorMessage;

  // Getters
  AnalysisState           get state        => _state;
  File?                  get selectedImage => _image;
  OutfitAnalysisResponse? get result        => _result;
  String?                get errorMessage  => _errorMessage;
  bool get isLoading => _state == AnalysisState.analyzing ||
                        _state == AnalysisState.saving;

  // ── 1. Görsel Seç ──────────────────────────────────────────────────────────
  Future<void> pickImage(ImageSource source) async {
    _setState(AnalysisState.pickingImage);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked != null) {
        _image = File(picked.path);
        _result = null;
        _setState(AnalysisState.idle);
      } else {
        _setState(AnalysisState.idle);
      }
    } catch (e) {
      _setError('Görsel seçilemedi: $e');
    }
  }

  // ── 2. Analiz Et ───────────────────────────────────────────────────────────
  Future<void> analyzeOutfit({String? userId, double? forcedLat, double? forcedLon}) async {
    if (_image == null) return;

    _setState(AnalysisState.analyzing);

    // Zorunlu lokasyon verildiyse onu kullan, yoksa GPS dene
    Position? position;
    if (forcedLat == null || forcedLon == null) {
      try {
        position = await _getLocation();
      } catch (_) {}
    }

    try {
      _result = await _api.classifyOutfit(
        imageFile: _image!,
        userId: userId,
        latitude:  forcedLat ?? position?.latitude,
        longitude: forcedLon ?? position?.longitude,
      );
      _setState(AnalysisState.done);
    } on ApiException catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Analiz hatası: $e');
    }
  }

  // ── 3. Firebase'e Kaydet ───────────────────────────────────────────────────
  Future<String?> saveToHistory() async {
    if (_image == null || _result == null) return null;

    _setState(AnalysisState.saving);
    try {
      // Görseli Storage'a yükleme işlemi iptal edildi (Spark ücretsiz plan uyumluluğu için)
      // final imageUrl = await _firestore.uploadOutfitImage(_image!);
      final imageUrl = ''; // Firestore limitini aşmamak için boş bırakıyoruz

      // Firestore'a kaydı ekle
      final docId = await _firestore.addOutfitEntry(
        label:            _result!.classification.label,
        labelTr:          _result!.classification.labelTr,
        confidence:       _result!.classification.confidence,
        imageUrl:         imageUrl,
        temperature:      _result!.suitability?.temperature,
        weatherCondition: _result!.suitability?.weatherCondition,
        isSuitable:       _result!.suitability?.isSuitable,
      );

      _setState(AnalysisState.done);
      return docId;
    } catch (e) {
      _setError('Kayıt hatası: $e');
      return null;
    }
  }

  // ── Sıfırla ───────────────────────────────────────────────────────────────
  void reset() {
    _image  = null;
    _result = null;
    _errorMessage = null;
    _setState(AnalysisState.idle);
  }

  // ── Yardımcılar ───────────────────────────────────────────────────────────
  void _setState(AnalysisState s) {
    _state = s;
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    _state = AnalysisState.error;
    notifyListeners();
  }

  Future<Position> _getLocation() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 5),
      ),
    );
  }
}
