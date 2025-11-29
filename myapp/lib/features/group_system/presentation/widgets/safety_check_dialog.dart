import 'package:flutter/material.dart';

/// Güvenlik kontrolü dialog'u
class SafetyCheckDialog extends StatelessWidget {
  final Map<String, int> stats;

  const SafetyCheckDialog({
    super.key,
    required this.stats,
  });

  static void show(BuildContext context, Map<String, int> stats) {
    showDialog(
      context: context,
      builder: (context) => SafetyCheckDialog(stats: stats),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Güvenlik Durumu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSafetyStatRow('Güvende', stats['safe'] ?? 0, Colors.green),
          _buildSafetyStatRow('Yardım Gerekli', stats['needHelp'] ?? 0, Colors.red),
          _buildSafetyStatRow('Bilinmiyor', stats['unknown'] ?? 0, Colors.orange),
          _buildSafetyStatRow('Çevrimdışı', stats['offline'] ?? 0, Colors.grey),
          const Divider(),
          _buildSafetyStatRow('Toplam', stats['total'] ?? 0, Colors.blue),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tamam'),
        ),
      ],
    );
  }

  Widget _buildSafetyStatRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 12),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            '$count',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}

