import 'package:flutter/material.dart';

/// Premium header widget'ı
class PremiumHeaderWidget extends StatelessWidget {
  final bool isActive;

  const PremiumHeaderWidget({
    super.key,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isActive
              ? [Colors.green, Colors.greenAccent]
              : [Colors.amber, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.diamond,
            size: isActive ? 64 : 48,
            color: Colors.white,
          ),
          SizedBox(height: isActive ? 16 : 12),
          Text(
            isActive ? 'Premium Aktif!' : 'Premium Üyelik',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isActive
                ? 'Premium üyeliğiniz aktif. Tüm özelliklere erişebilirsiniz.'
                : 'Gelişmiş güvenlik ve uyarı sistemi',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

