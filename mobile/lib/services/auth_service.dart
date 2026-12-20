// mobile/lib/services/auth_service.dart
// ─────────────────────────────────────
// Firebase Authentication işlemleri:
//   - E-posta / şifre ile kayıt & giriş
//   - Google Sign-In
//   - Oturum durumu dinleme
//   - Çıkış & şifre sıfırlama

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn? _googleSignIn = kIsWeb ? null : GoogleSignIn();

  // Anlık kullanıcı (null = oturum kapalı)
  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;
  String? get userId => _auth.currentUser?.uid;
  String? get displayName => _auth.currentUser?.displayName;
  String? get email => _auth.currentUser?.email;
  String? get photoURL => _auth.currentUser?.photoURL;

  // Oturum durumunu gerçek zamanlı dinle
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  AuthService() {
    // Auth state değişince UI'ı güncelle
    _auth.authStateChanges().listen((_) => notifyListeners());
  }

  // ─── E-posta / Şifre ile Kayıt ───────────────────────────────────────────
  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Kullanıcı adını kaydet
      await credential.user?.updateDisplayName(displayName);
      await credential.user?.reload();
      notifyListeners();
      return credential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  // ─── E-posta / Şifre ile Giriş ────────────────────────────────────────────
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      notifyListeners();
      return credential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  // ─── Google ile Giriş ─────────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      throw Exception('Google ile giriş bu web kurulumunda henüz yapılandırılmadı.');
    }

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn!.signIn();
      if (googleUser == null) return null; // Kullanıcı iptal etti

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      notifyListeners();
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    } catch (e) {
      throw Exception('Google ile giriş başarısız: $e');
    }
  }

  // ─── Çıkış ────────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleSignIn != null) {
      await _googleSignIn.signOut();
    }
    notifyListeners();
  }

  // ─── Şifre Sıfırlama ──────────────────────────────────────────────────────
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e.code));
    }
  }

  // ─── Firebase hata kodlarını Türkçe'ye çevirir ────────────────────────────
  String _mapAuthError(String code) {
    const errors = {
      'email-already-in-use':   'Bu e-posta zaten kullanımda.',
      'weak-password':           'Şifre en az 6 karakter olmalı.',
      'user-not-found':          'Kullanıcı bulunamadı.',
      'wrong-password':          'Hatalı şifre.',
      'invalid-credential':      'E-posta veya şifre hatalı.',
      'invalid-email':           'Geçersiz e-posta adresi.',
      'too-many-requests':       'Çok fazla deneme. Lütfen bekleyin.',
      'network-request-failed':  'İnternet bağlantısı yok.',
      'account-exists-with-different-credential':
          'Bu e-posta farklı bir yöntemle kayıtlı.',
    };
    return errors[code] ?? 'Hata: $code';
  }
}
