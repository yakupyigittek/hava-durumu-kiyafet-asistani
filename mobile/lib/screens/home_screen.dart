import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../providers/outfit_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import 'result_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Malatya Koordinatları
  final double malatyaLat = 38.3552;
  final double malatyaLon = 38.3095;
  
  Map<String, dynamic>? _weatherData;
  bool _isLoadingWeather = true;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    try {
      final data = await ApiService().getWeather(malatyaLat, malatyaLon);
      if (mounted) {
        setState(() {
          _weatherData = data;
          _isLoadingWeather = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingWeather = false);
      }
    }
  }

  void _startAnalysis(ImageSource source) async {
    final provider = Provider.of<OutfitProvider>(context, listen: false);
    
    // Yükleme ekranını Modal ile göster (engellemek için)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
    );

    await provider.pickImage(source);

    final selectedImage = provider.selectedImage;

    if (selectedImage != null) {
      // Malatya konumunu zorla ekleyerek analiz et
      await provider.analyzeOutfit(forcedLat: malatyaLat, forcedLon: malatyaLon);
      
      if (!mounted) return;
      Navigator.pop(context); // Dialogu kapat
      
      if (provider.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
      } else if (provider.result != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              image: selectedImage,
              result: provider.result!,
            ),
          ),
        );
      }
    } else {
      if (!mounted) return;
      Navigator.pop(context); // Seçim iptal edildiyse
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.white),
              title: const Text('Kamera', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _startAnalysis(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.white),
              title: const Text('Galeri', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _startAnalysis(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Kıyafet Asistanı', style: TextStyle(color: AppTheme.primaryColor)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppTheme.surfaceColor,
                  title: const Text('Çıkış Yap', style: TextStyle(color: Colors.white)),
                  content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?', style: TextStyle(color: Colors.white70)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('İptal', style: TextStyle(color: Colors.white70)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Çıkış', style: TextStyle(color: AppTheme.primaryColor)),
                    ),
                  ],
                ),
              );

              if (confirm == true && mounted) {
                try {
                  await Provider.of<AuthService>(context, listen: false).signOut();
                  if (mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Çıkış yapılamadı: $e')),
                    );
                  }
                }
              }
            },
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hava Durumu Widget'ı (Dinamik)
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: _isLoadingWeather
                    ? const Center(child: CircularProgressIndicator())
                    : _weatherData == null
                        ? const Center(child: Text("Hava durumu alınamadı", style: TextStyle(color: Colors.white70)))
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${_weatherData!['city']} Hava', style: Theme.of(context).textTheme.bodyMedium),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_weatherData!['description']}, ${_weatherData!['temp'].toStringAsFixed(1)}°C',
                                    style: Theme.of(context).textTheme.titleLarge,
                                  ),
                                ],
                              ),
                              const Icon(Icons.cloud_rounded, color: Colors.lightBlueAccent, size: 48),
                            ],
                          ),
              ),
              const SizedBox(height: 32),
              
              // Geçmiş Kombinler
              Text('Son Kombinlerim', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirestoreService().getHistoryStream(limit: 5),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text("Geçmiş yüklenemedi.", style: TextStyle(color: Colors.white70)));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_toggle_off_rounded, size: 60, color: Colors.white.withOpacity(0.1)),
                            const SizedBox(height: 16),
                            Text('Henüz bir kıyafet kaydetmediniz.', style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                        final labelTr = data['labelTr'] ?? 'Bilinmiyor';
                        final confidence = (data['confidence'] ?? 0.0) * 100;
                        final temp = data['temperature']?.toStringAsFixed(1) ?? '--';
                        return Card(
                          color: Colors.white.withOpacity(0.05),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            leading: const Icon(Icons.checkroom, color: AppTheme.primaryColor),
                            title: Text(labelTr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            subtitle: Text('%${confidence.toStringAsFixed(0)} emin • $temp°C', style: const TextStyle(color: Colors.white70)),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              
              // Analiz Başlat
              const SizedBox(height: 16),
              PrimaryButton(
                text: 'Yeni Kıyafet Analizi',
                icon: Icons.auto_awesome_rounded,
                onPressed: _showImageSourceDialog,
              )
            ],
          ),
        ),
      ),
    );
  }
}
