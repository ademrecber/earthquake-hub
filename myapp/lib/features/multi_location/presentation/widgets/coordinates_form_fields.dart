import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'map_location_picker.dart';

class CoordinatesFormFields extends StatefulWidget {
  final TextEditingController latitudeController;
  final TextEditingController longitudeController;

  const CoordinatesFormFields({
    super.key,
    required this.latitudeController,
    required this.longitudeController,
  });

  @override
  State<CoordinatesFormFields> createState() => _CoordinatesFormFieldsState();
}

class _CoordinatesFormFieldsState extends State<CoordinatesFormFields> {
  String? _selectedLocationName;
  bool _isLoadingLocation = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLocation = widget.latitudeController.text.isNotEmpty &&
        widget.longitudeController.text.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Konum Seçimi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Seçilen konum gösterimi
            if (hasLocation) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.green.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedLocationName ?? 'Konum Seçildi',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${widget.latitudeController.text}, ${widget.longitudeController.text}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Konum seçim butonları
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        _isLoadingLocation ? null : () => _getCurrentLocation(),
                    icon: _isLoadingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(_isLoadingLocation
                        ? 'Tespit Ediliyor...'
                        : 'Konumumu Tespit Et'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openMapPicker(context),
                    icon: const Icon(Icons.map),
                    label: const Text('Haritadan Seç'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Manuel koordinat girişi butonu
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => _showManualCoordinateDialog(context),
                icon: const Icon(Icons.edit_location),
                label: const Text('Manuel Koordinat Girişi'),
              ),
            ),

            const SizedBox(height: 8),

            Row(
              children: [],
            ),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mevcut konumunuzu otomatik tespit edebilir veya haritadan manuel seçim yapabilirsiniz',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    setState(() => _isLoadingLocation = true);

    try {
      // Konum servislerinin açık olup olmadığını kontrol et
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Konum servisleri kapalı. Lütfen açın.');
      }

      // Konum izni kontrol et
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Konum izni reddedildi');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
            'Konum izni kalıcı olarak reddedildi. Ayarlardan açın.');
      }

      // Mevcut konumu al (timeout ile)
      final position = await Geolocator.getCurrentPosition(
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

      // Koordinatları kaydet
      widget.latitudeController.text = position.latitude.toStringAsFixed(4);
      widget.longitudeController.text = position.longitude.toStringAsFixed(4);

      setState(() {
        _selectedLocationName = 'Mevcut Konumum';
        _isLoadingLocation = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konum başarıyla tespit edildi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingLocation = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Konum tespit edilemedi: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _openMapPicker(BuildContext context) {
    try {
      final currentLat = double.tryParse(widget.latitudeController.text);
      final currentLng = double.tryParse(widget.longitudeController.text);

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => MapLocationPicker(
            initialLatitude: currentLat,
            initialLongitude: currentLng,
            onLocationSelected: (lat, lng, address) {
              widget.latitudeController.text = lat.toStringAsFixed(4);
              widget.longitudeController.text = lng.toStringAsFixed(4);
              setState(() {
                _selectedLocationName =
                    address.isNotEmpty ? address : 'Haritadan Seçilen Konum';
              });
            },
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Harita açılamadı: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showManualCoordinateDialog(BuildContext context) {
    final latController = TextEditingController();
    final lngController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manuel Koordinat Girişi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: latController,
              decoration: const InputDecoration(
                labelText: 'Enlem (Latitude)',
                hintText: 'Örn: 41.0082',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: lngController,
              decoration: const InputDecoration(
                labelText: 'Boylam (Longitude)',
                hintText: 'Örn: 28.9784',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              final lat = double.tryParse(latController.text);
              final lng = double.tryParse(lngController.text);

              if (lat != null &&
                  lng != null &&
                  lat >= -90 &&
                  lat <= 90 &&
                  lng >= -180 &&
                  lng <= 180) {
                widget.latitudeController.text = lat.toStringAsFixed(4);
                widget.longitudeController.text = lng.toStringAsFixed(4);
                setState(() {
                  _selectedLocationName = 'Manuel Giriş';
                });
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Geçersiz koordinatlar'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
