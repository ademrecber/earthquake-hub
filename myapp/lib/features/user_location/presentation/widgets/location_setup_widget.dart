import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';

class LocationSetupWidget extends StatefulWidget {
  final Function(double lat, double lng, String address) onLocationSet;

  const LocationSetupWidget({
    super.key,
    required this.onLocationSet,
  });

  @override
  State<LocationSetupWidget> createState() => _LocationSetupWidgetState();
}

class _LocationSetupWidgetState extends State<LocationSetupWidget> {
  bool _isDetecting = false;
  String? _detectedLocation;
  double? _detectedLat;
  double? _detectedLng;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final language = state is SettingsLoaded ? state.settings.language : 'tr';
        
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
                      AppLocalizations.getText('set_your_location', language),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.getText('location_help_text', language),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isDetecting ? null : _detectLocation,
                    icon: _isDetecting 
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(
                      _isDetecting 
                          ? AppLocalizations.getText('detecting_location', language)
                          : AppLocalizations.getText('detect_my_location', language),
                    ),
                  ),
                ),
                
                if (_detectedLocation != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              AppLocalizations.getText('location_detected', language),
                              style: TextStyle(
                                color: Colors.green[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _detectedLocation!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _detectedLocation = null;
                                    _detectedLat = null;
                                    _detectedLng = null;
                                  });
                                },
                                child: Text(AppLocalizations.getText('cancel', language)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.onLocationSet(
                                    _detectedLat!,
                                    _detectedLng!,
                                    _detectedLocation!,
                                  );
                                },
                                child: Text(AppLocalizations.getText('confirm_location', language)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                
                Text(
                  AppLocalizations.getText('or_select_manually', language),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                
                _buildCitySelector(language),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCitySelector(String language) {
    final cities = [
      {'name': 'İstanbul', 'lat': 41.0082, 'lng': 28.9784},
      {'name': 'Ankara', 'lat': 39.9334, 'lng': 32.8597},
      {'name': 'İzmir', 'lat': 38.4192, 'lng': 27.1287},
      {'name': 'Bursa', 'lat': 40.1826, 'lng': 29.0665},
      {'name': 'Antalya', 'lat': 36.8969, 'lng': 30.7133},
      {'name': 'Adana', 'lat': 37.0000, 'lng': 35.3213},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: cities.map((city) {
        return ActionChip(
          label: Text(city['name'] as String),
          onPressed: () {
            widget.onLocationSet(
              city['lat'] as double,
              city['lng'] as double,
              city['name'] as String,
            );
          },
        );
      }).toList(),
    );
  }

  Future<void> _detectLocation() async {
    setState(() {
      _isDetecting = true;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showPermissionDeniedDialog();
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      String address = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      
      setState(() {
        _detectedLocation = address;
        _detectedLat = position.latitude;
        _detectedLng = position.longitude;
      });

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Konum tespit edilemedi')),
        );
      }
    } finally {
      setState(() {
        _isDetecting = false;
      });
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konum İzni Gerekli'),
        content: const Text('Konumunuzu tespit etmek için izin gerekli. Manuel seçim yapabilirsiniz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}