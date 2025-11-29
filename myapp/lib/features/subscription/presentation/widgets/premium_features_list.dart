import 'package:flutter/material.dart';

/// Premium özellikler listesi widget'ı
class PremiumFeaturesList extends StatelessWidget {
  const PremiumFeaturesList({super.key});

  @override
  Widget build(BuildContext context) {
    final features = [
      'Sınırsız konum takibi',
      'WhatsApp uyarıları',
      'SOS acil yardım',
      'Aile grup sistemi',
      'Sosyal medya entegrasyonu',
      'AI akıllı asistan',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Premium Özellikler',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...features.map((feature) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 20),
                      const SizedBox(width: 12),
                      Text(feature),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

