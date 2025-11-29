import 'package:flutter/material.dart';
import '../../../../core/premium/premium_manager.dart';

/// Premium abonelik bilgileri widget'ı
class PremiumSubscriptionInfo extends StatelessWidget {
  const PremiumSubscriptionInfo({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Abonelik Bilgileri',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Abonelik Tipi: ${PremiumManager.instance.subscriptionType}',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Premium özellikleriniz aktif.',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

