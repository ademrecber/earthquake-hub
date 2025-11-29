import 'package:flutter/material.dart';
import 'earthquake_markers_widget.dart';

class EarthquakeDetailsDialog {
  static void show(BuildContext context, dynamic earthquake, bool showFaultInfo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.location_on,
              color: EarthquakeMarkersWidget.getMarkerColor(earthquake.magnitude),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Deprem Detayları',
                style: TextStyle(
                  color: EarthquakeMarkersWidget.getMarkerColor(earthquake.magnitude),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailItem('📊 Büyüklük', '${earthquake.magnitude}'),
            _buildDetailItem('📍 Konum', earthquake.location),
            _buildDetailItem('🕰️ Zaman', _formatTime(earthquake.timestamp)),
            _buildDetailItem('🌍 Enlem', '${earthquake.latitude.toStringAsFixed(4)}'),
            _buildDetailItem('🌎 Boylam', '${earthquake.longitude.toStringAsFixed(4)}'),
            if (showFaultInfo) ...[
              const Divider(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '🔴 Bu bölge aktif fay hattı üzerinde',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  static Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  static String _formatTime(DateTime? timestamp) {
    if (timestamp == null) return 'Bilinmiyor';
    
    // UTC saat dönüşümü - saat dilimi farkını düzelt
    final now = DateTime.now().toUtc();
    final earthquakeTime = timestamp.toUtc();
    final diff = now.difference(earthquakeTime);
    
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} dakika önce';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} saat önce';
    } else {
      return '${diff.inDays} gün önce';
    }
  }
}