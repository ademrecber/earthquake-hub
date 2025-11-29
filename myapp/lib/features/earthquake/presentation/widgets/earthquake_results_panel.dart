import 'package:flutter/material.dart';
import '../../../earthquake_filter/domain/entities/earthquake_filter_entity.dart';

class EarthquakeResultsPanel extends StatelessWidget {
  final int earthquakeCount;
  final EarthquakeFilterEntity currentFilter;

  const EarthquakeResultsPanel({
    super.key,
    required this.earthquakeCount,
    required this.currentFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(color: Colors.blue.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.analytics, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                '📊 $earthquakeCount deprem bulundu',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '🔄 Canlı',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildFilterChip('Büyüklük', '>${currentFilter.magnitudeRange.min.toStringAsFixed(1)}', Colors.orange),
              const SizedBox(width: 8),
              _buildFilterChip('Yarıçap', '${currentFilter.radiusKm}km', Colors.purple),
              const SizedBox(width: 8),
              _buildFilterChip('Derinlik', '${currentFilter.depthRange.min}-${currentFilter.depthRange.max}km', Colors.brown),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}