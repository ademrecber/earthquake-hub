import 'package:flutter/material.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';

/// Premium gerekli widget'ı
class PremiumRequiredWidget extends StatelessWidget {
  const PremiumRequiredWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aile Grupları'),
        backgroundColor: Colors.indigo,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Premium Özellik',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Aile grup sistemi premium üyelik gerektirir',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PremiumUpgradePage(),
                  ),
                ),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                child: const Text('Premium Üyelik Al'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

