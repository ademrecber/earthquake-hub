import 'package:flutter/material.dart';
import 'location_gps_widget.dart';
import 'city_selector_widget.dart';

class EnhancedLocationSetupWidget extends StatelessWidget {
  final Function(double lat, double lng, String address) onLocationSet;

  const EnhancedLocationSetupWidget({
    super.key,
    required this.onLocationSet,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Konumunuzu Belirleyin',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Yakınındaki depremleri görmek için konumunuzu belirleyin',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            
            SizedBox(
              width: double.infinity,
              child: LocationGpsWidget(onLocationSet: onLocationSet),
            ),
            
            const SizedBox(height: 12),
            
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showMapPicker(context),
                icon: const Icon(Icons.map),
                label: const Text('Haritadan Seç'),
              ),
            ),
            
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            
            CitySelectorWidget(onLocationSet: onLocationSet),
          ],
        ),
      ),
    );
  }

  void _showMapPicker(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Harita seçici yakında eklenecek')),
    );
  }
}