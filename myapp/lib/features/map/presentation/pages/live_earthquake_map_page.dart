import 'package:flutter/material.dart';
import '../../../../shared/widgets/modular_map/live_earthquake_overlay.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../../../core/utils/app_localizations.dart';

class LiveEarthquakeMapPage extends StatefulWidget {
  const LiveEarthquakeMapPage({super.key});

  @override
  State<LiveEarthquakeMapPage> createState() => _LiveEarthquakeMapPageState();
}

class _LiveEarthquakeMapPageState extends State<LiveEarthquakeMapPage> {
  EarthquakeEntity? _selectedEarthquake;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.translate('live_earthquake_map', localizations.languageCode)),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {}); // Haritayı yenile
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LiveEarthquakeOverlay(
                showAlertCircles: true,
                showWaveAnimation: true,
                onEarthquakeSelected: (earthquake) {
                  setState(() {
                    _selectedEarthquake = earthquake;
                  });
                  _showEarthquakeDetails(earthquake);
                },
              ),
            ),
            if (_selectedEarthquake != null)
              _buildEarthquakeInfo(_selectedEarthquake!),
          ],
        ),
      ),
    );
  }

  Widget _buildEarthquakeInfo(EarthquakeEntity earthquake) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12), // Daha kompakt
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'M${earthquake.magnitude.toStringAsFixed(1)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _selectedEarthquake = null;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            earthquake.location,
            style: const TextStyle(fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            _formatDateTime(earthquake.dateTime),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.location_on,
                size: 16,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Text(
                '${earthquake.latitude.toStringAsFixed(3)}, ${earthquake.longitude.toStringAsFixed(3)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEarthquakeDetails(EarthquakeEntity earthquake) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deprem Detayları',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Büyüklük', 'M${earthquake.magnitude.toStringAsFixed(1)}'),
            _buildDetailRow('Konum', earthquake.location),
            _buildDetailRow('Tarih', _formatDateTime(earthquake.dateTime)),
            _buildDetailRow('Koordinatlar', '${earthquake.latitude.toStringAsFixed(4)}, ${earthquake.longitude.toStringAsFixed(4)}'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}.${dateTime.month.toString().padLeft(2, '0')}.${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}