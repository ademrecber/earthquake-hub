import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';

class CitySelectorWidget extends StatelessWidget {
  final Function(double lat, double lng, String address) onLocationSet;

  const CitySelectorWidget({super.key, required this.onLocationSet});

  @override
  Widget build(BuildContext context) {
    final cities = [
      {'name': 'İstanbul', 'lat': 41.0082, 'lng': 28.9784},
      {'name': 'Ankara', 'lat': 39.9334, 'lng': 32.8597},
      {'name': 'İzmir', 'lat': 38.4192, 'lng': 27.1287},
      {'name': 'Bursa', 'lat': 40.1826, 'lng': 29.0665},
      {'name': 'Antalya', 'lat': 36.8969, 'lng': 30.7133},
      {'name': 'Adana', 'lat': 37.0000, 'lng': 35.3213},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Veya hızlı seçim yapın:',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 120),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cities.map((city) {
                return ActionChip(
                  label: Text(city['name'] as String),
                  onPressed: () => _selectCity(city),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectCity(Map<String, dynamic> city) async {
    final lat = city['lat'] as double;
    final lng = city['lng'] as double;
    final name = city['name'] as String;
    
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      final address = placemarks.isNotEmpty
          ? '${placemarks.first.locality}, ${placemarks.first.country}'
          : name;
      onLocationSet(lat, lng, address);
    } catch (e) {
      onLocationSet(lat, lng, name);
    }
  }
}