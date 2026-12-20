// mobile/lib/services/firestore_service.dart
// ────────────────────────────────────────────
// Kombin geçmişini Firestore'da saklar ve okur.
// Firebase Storage'a görsel yükler.
//
// Firestore koleksiyon yapısı:
//   history/
//     {userId}/
//       entries/
//         {docId}: { label, confidence, imageUrl, temp, date, ... }

import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db      = FirebaseFirestore.instance;
  final FirebaseStorage   _storage = FirebaseStorage.instance;
  final FirebaseAuth      _auth    = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  // ─── Görsel Yükle (Firebase Storage) ──────────────────────────────────────
  ///
  /// Fotoğrafı Storage'a yükler, download URL döner.
  /// Yol: outfits/{userId}/{timestamp}.jpg
  ///
  Future<String> uploadOutfitImage(File imageFile) async {
    if (_userId == null) throw Exception('Oturum açık değil.');

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage
        .ref()
        .child('outfits')
        .child(_userId!)
        .child('$timestamp.jpg');

    final uploadTask = await ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    return await uploadTask.ref.getDownloadURL();
  }

  // ─── Kombin Kaydı Ekle (Firestore) ────────────────────────────────────────
  Future<String> addOutfitEntry({
    required String label,
    required String labelTr,
    required double confidence,
    required String imageUrl,
    double? temperature,
    String? weatherCondition,
    bool? isSuitable,
    String? note,
  }) async {
    if (_userId == null) throw Exception('Oturum açık değil.');

    final docRef = await _db
        .collection('history')
        .doc(_userId)
        .collection('entries')
        .add({
      'label':            label,
      'labelTr':          labelTr,
      'confidence':       confidence,
      'imageUrl':         imageUrl,
      'temperature':      temperature,
      'weatherCondition': weatherCondition,
      'isSuitable':       isSuitable,
      'note':             note,
      'createdAt':        FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // ─── Son N Kombini Getir ────────────────────────────────────────────────────
  Stream<QuerySnapshot> getHistoryStream({int limit = 20}) {
    if (_userId == null) return const Stream.empty();

    return _db
        .collection('history')
        .doc(_userId)
        .collection('entries')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  // ─── Kayıt Sil ──────────────────────────────────────────────────────────────
  Future<void> deleteEntry(String docId) async {
    if (_userId == null) throw Exception('Oturum açık değil.');

    // Firestore dökümanını sil
    await _db
        .collection('history')
        .doc(_userId)
        .collection('entries')
        .doc(docId)
        .delete();
  }
}
