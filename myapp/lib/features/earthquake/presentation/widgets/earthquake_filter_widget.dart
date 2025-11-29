import 'package:flutter/material.dart';

class EarthquakeFilterWidget extends StatelessWidget {
  final String selectedSource;
  final double minMagnitude;
  final String timeFilter;
  final Function(String) onSourceChanged;
  final Function(double) onMagnitudeChanged;
  final Function(String) onTimeFilterChanged;

  const EarthquakeFilterWidget({
    super.key,
    required this.selectedSource,
    required this.minMagnitude,
    required this.timeFilter,
    required this.onSourceChanged,
    required this.onMagnitudeChanged,
    required this.onTimeFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Veri Kaynağı
          const Text('Veri Kaynağı', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildSourceChip('all', '🌍 Tümü'),
              _buildSourceChip('afad', '🇹🇷 AFAD'),
              _buildSourceChip('usgs', '🌎 USGS'),
            ],
          ),
          const SizedBox(height: 16),
          
          // Zaman Filtresi
          const Text('Zaman Aralığı', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildTimeChip('1h', 'Son 1 Saat'),
              _buildTimeChip('6h', 'Son 6 Saat'),
              _buildTimeChip('24h', 'Son 24 Saat'),
              _buildTimeChip('7d', 'Son 7 Gün'),
            ],
          ),
          const SizedBox(height: 16),
          
          // Büyüklük Filtresi
          Row(
            children: [
              const Text('Min Büyüklük:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 16),
              Expanded(
                child: Slider(
                  value: minMagnitude,
                  min: 1.0,
                  max: 8.0,
                  divisions: 14,
                  label: 'M${minMagnitude.toStringAsFixed(1)}',
                  onChanged: onMagnitudeChanged,
                ),
              ),
              Text('M${minMagnitude.toStringAsFixed(1)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSourceChip(String value, String label) {
    final isSelected = selectedSource == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSourceChanged(value),
      selectedColor: Colors.blue.withValues(alpha: 0.2),
      checkmarkColor: Colors.blue,
    );
  }

  Widget _buildTimeChip(String value, String label) {
    final isSelected = timeFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTimeFilterChanged(value),
      selectedColor: Colors.green.withValues(alpha: 0.2),
      checkmarkColor: Colors.green,
    );
  }
}