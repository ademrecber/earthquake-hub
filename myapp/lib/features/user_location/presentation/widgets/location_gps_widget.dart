import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationGpsWidget extends StatefulWidget {
  final Function(double lat, double lng, String address) onLocationSet;

  const LocationGpsWidget({super.key, required this.onLocationSet});

  @override
  State<LocationGpsWidget> createState() => _LocationGpsWidgetState();
}

class _LocationGpsWidgetState extends State<LocationGpsWidget> {
  bool _isDetecting = false;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _isDetecting ? null : _detectLocation,
      icon: _isDetecting
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.my_location),
      label: Text(_isDetecting ? 'Tespit ediliyor...' : 'GPS ile Tespit Et'),
    );
  }

  Future<void> _detectLocation() async {
    if (!mounted) return;
    setState(() => _isDetecting = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            _showError('Konum izni reddedildi');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          _showError('Konum izni kalıcı olarak reddedildi. Ayarlardan açın.');
        }
        return;
      }

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          _showError('Konum servisleri kapalı. Lütfen açın.');
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10), // 10 saniye timeout
        ),
      ).timeout(
        const Duration(seconds: 15), // Ekstra timeout güvenliği
        onTimeout: () {
          throw Exception('Konum alınamadı: Zaman aşımı');
        },
      );

      if (!mounted) return;

      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
                position.latitude, position.longitude)
            .timeout(const Duration(seconds: 5));

        String address = placemarks.isNotEmpty
            ? '${placemarks.first.locality ?? ''}, ${placemarks.first.country ?? ''}'
            : 'Lat: ${position.latitude.toStringAsFixed(4)}';

        if (mounted) {
          widget.onLocationSet(position.latitude, position.longitude, address);
        }
      } catch (e) {
        // Geocoding failed, use coordinates only
        if (mounted) {
          widget.onLocationSet(position.latitude, position.longitude,
              'Lat: ${position.latitude.toStringAsFixed(4)}');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Konum alınamadı: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isDetecting = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
