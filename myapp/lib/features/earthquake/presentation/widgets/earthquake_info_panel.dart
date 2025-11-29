import 'package:flutter/material.dart';
import '../../../earthquake_filter/domain/entities/earthquake_filter_entity.dart';

class EarthquakeInfoPanel extends StatelessWidget {
  final EarthquakeFilterEntity currentFilter;
  final DateTime? lastRefresh;

  const EarthquakeInfoPanel({
    super.key,
    required this.currentFilter,
    this.lastRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.withValues(alpha: 0.1), Colors.green.withValues(alpha: 0.1)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.source, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              const Text(
                '🌍 Çoklu Kaynak:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(width: 8),
              _buildSourceChip('AFAD', Colors.red),
              const SizedBox(width: 4),
              _buildSourceChip('USGS', Colors.blue),
              const SizedBox(width: 4),
              _buildSourceChip('Global', Colors.orange),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: Colors.green),
              const SizedBox(width: 8),
              Text(
                '🕐 ${currentFilter.timeRange.label}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (lastRefresh != null) ...[
                const Icon(Icons.update, size: 14, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  _getTimeAgo(lastRefresh!),
                  style: const TextStyle(fontSize: 11, color: Colors.green),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSourceChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    // UTC saat dönüşümü - saat dilimi farkını düzelt
    final now = DateTime.now().toUtc();
    final refreshTime = dateTime.toUtc();
    final difference = now.difference(refreshTime);
    
    if (difference.inSeconds < 60) {
      return 'Az önce';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}dk önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}s önce';
    } else {
      return '${difference.inDays}g önce';
    }
  }
}