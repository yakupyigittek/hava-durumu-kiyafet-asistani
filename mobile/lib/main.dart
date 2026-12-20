// mobile/lib/main.dart
// ─────────────────────
// Flutter uygulamasının başlangıç noktası.
// .env yüklenir → Firebase başlatılır → uygulama ayağa kalkar.
//
// Mimari NOT: ML modeli bu uygulamaya gömülü DEĞİLDİR.
// Kıyafet sınıflandırması FastAPI backend'indeki CNN modeline
// HTTP isteği gönderilerek yapılır (backend/ml/model_loader.py).

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'providers/outfit_provider.dart';
import 'screens/splash_screen.dart';

void main() async {
  // Flutter binding'lerini başlat (async main için zorunlu)
  WidgetsFlutterBinding.ensureInitialized();

  // .env dosyasını yükle (API_BASE_URL ve diğer ayarlar)
  await dotenv.load(fileName: '.env');

  // Firebase'i başlat
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const KiyafetAsistaniApp());
}

class KiyafetAsistaniApp extends StatelessWidget {
  const KiyafetAsistaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Kimlik doğrulama durumunu uygulama genelinde izler
        ChangeNotifierProvider(create: (_) => AuthService()),

        // Kıyafet analiz sonuçlarını ve geçmişi yönetir
        ChangeNotifierProvider(create: (_) => OutfitProvider()),
      ],
      child: MaterialApp(
        title: 'Kıyafet Asistanı',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6C63FF),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
