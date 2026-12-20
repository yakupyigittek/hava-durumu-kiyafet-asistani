import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/outfit_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';

class ResultScreen extends StatelessWidget {
  final File image;
  final OutfitAnalysisResponse result;

  const ResultScreen({super.key, required this.image, required this.result});

  String _getLabelTr(String key) {
    const trMap = {
      "tshirt": "Tişört", "gomlek": "Gömlek", "pantolon": "Pantolon",
      "esofman_alti": "Eşofman Altı", "ceket": "Ceket", "sweatshirt": "Sweatshirt",
      "elbise": "Elbise", "top": "Top", "sort": "Şort", "kazak": "Kazak",
      "mont": "Mont", "yelek": "Yelek",
    };
    return trMap[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<OutfitProvider>(context);

    final classification = result.classification;
    final suitability = result.suitability;
    final bool isSuitable = suitability?.isSuitable ?? true; // fallback

    // Diğer olasılıkları hazırla ve sırala
    final otherPredictions = classification.allScores.entries
        .where((e) => e.key != classification.label && e.value > 0.05)
        .toList();
    otherPredictions.sort((a, b) => b.value.compareTo(a.value));
    final topOtherPredictions = otherPredictions.take(2).toList();

    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text('Analiz Sonucu'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Seçilen Resim
            Hero(
              tag: 'outfit_img',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(
                  image,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Tespit Sonucu Kartı
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Tespit Edilen', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(classification.labelTr, style: Theme.of(context).textTheme.displayMedium),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.5)),
                        ),
                        child: Text('%${(classification.confidence * 100).toStringAsFixed(1)} Emin', 
                          style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)
                        ),
                      )
                    ],
                  ),

                  // ─── Diğer Olasılıklar (Eğer %5'ten büyük farklı tespit varsa göster) ───
                  if (topOtherPredictions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white24),
                    const SizedBox(height: 8),
                    Text('Resimdeki Diğer Detaylar (Olasılıklar)', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70)),
                    const SizedBox(height: 8),

                    ...topOtherPredictions.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_getLabelTr(e.key), style: const TextStyle(color: Colors.white)),
                              Text('%${(e.value * 100).toStringAsFixed(1)}', style: const TextStyle(color: Colors.white54)),
                            ],
                          ),
                        )),
                  ]
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Uygunluk Kartı
            if (suitability != null) 
              GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isSuitable ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                          color: isSuitable ? Colors.greenAccent : AppTheme.errorColor,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isSuitable ? 'Harika Seçim!' : 'Dikkat!',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: isSuitable ? Colors.greenAccent : AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(suitability.reason, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 8),
                    Text(suitability.recommendation, style: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            
            const SizedBox(height: 32),
            
            // Kaydet Butonu
            PrimaryButton(
              text: 'Kombinlerime Ekle',
              icon: Icons.bookmark_add_outlined,
              isLoading: provider.state == AnalysisState.saving,
              onPressed: () async {
                final docId = await provider.saveToHistory();
                if (context.mounted) {
                  if (docId != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kombin başarıyla kaydedildi!')),
                    );
                    Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Hata: ${provider.errorMessage ?? "Kaydedilemedi"}')),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                provider.reset();
                Navigator.pop(context);
              }, 
              child: const Text('İptal Et', style: TextStyle(color: Colors.white54))
            )
          ],
        ),
      ),
    );
  }
}
