import 'package:flutter/material.dart';
import '../../domain/entities/earthquake_details_entity.dart';

class EarthquakeDetailsCard extends StatelessWidget {
  final EarthquakeDetailsEntity details;

  const EarthquakeDetailsCard({
    super.key,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Derinlik Bilgisi
            _buildDetailRow(
              context,
              Icons.vertical_align_bottom,
              'Derinlik',
              '${details.depth.toStringAsFixed(1)} km',
              details.depthCategory,
              _getDepthColor(details.depth),
            ),
            
            const Divider(),
            
            // Fay Hattı
            if (details.faultLine != null)
              _buildDetailRow(
                context,
                Icons.terrain,
                'Fay Hattı',
                details.faultLine!,
                details.riskLevel,
                Colors.orange,
              ),
            
            const Divider(),
            
            // Şiddet
            _buildDetailRow(
              context,
              Icons.vibration,
              'Şiddet',
              details.intensity,
              'Mercalli Ölçeği',
              _getIntensityColor(details.intensity),
            ),
            
            const Divider(),
            
            // Tsunami Riski
            if (details.tsunamiRisk != null)
              _buildDetailRow(
                context,
                Icons.waves,
                'Tsunami',
                details.tsunamiRisk!,
                'Deniz seviyesi kontrolü',
                Colors.blue,
              ),
            
            const Divider(),
            
            // Aftershock Bilgisi
            _buildAftershockInfo(context),
            
            const Divider(),
            
            // Geçmiş Analizi
            if (details.history != null)
              _buildHistoryInfo(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
    String subtitle,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAftershockInfo(BuildContext context) {
    if (details.aftershocks.isEmpty) {
      return _buildDetailRow(
        context,
        Icons.timeline,
        'Artçı Sarsıntı',
        'Beklenmez',
        'Büyüklük yetersiz',
        Colors.green,
      );
    }

    final strongestAftershock = details.aftershocks.first;
    return _buildDetailRow(
      context,
      Icons.timeline,
      'Artçı Sarsıntı',
      '${details.aftershocks.length} adet bekleniyor',
      'En güçlüsü: ${strongestAftershock.magnitude.toStringAsFixed(1)}',
      Colors.orange,
    );
  }

  Widget _buildHistoryInfo(BuildContext context) {
    final history = details.history!;
    return _buildDetailRow(
      context,
      Icons.history,
      'Bölge Geçmişi',
      '${history.totalCount} deprem',
      'Ortalama: ${history.averageMagnitude.toStringAsFixed(1)}',
      Colors.purple,
    );
  }

  Color _getDepthColor(double depth) {
    if (depth <= 10) return Colors.red;
    if (depth <= 70) return Colors.orange;
    if (depth <= 300) return Colors.blue;
    return Colors.green;
  }

  Color _getIntensityColor(String intensity) {
    if (intensity.contains('IX')) return Colors.red;
    if (intensity.contains('VIII')) return Colors.deepOrange;
    if (intensity.contains('VII')) return Colors.orange;
    if (intensity.contains('VI')) return Colors.amber;
    return Colors.green;
  }
}