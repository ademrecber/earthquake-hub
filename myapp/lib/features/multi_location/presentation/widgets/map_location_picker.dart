import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapLocationPicker extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final Function(double latitude, double longitude, String address)
      onLocationSelected;

  const MapLocationPicker({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    required this.onLocationSelected,
  });

  @override
  State<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends State<MapLocationPicker> {
  GoogleMapController? _controller;
  LatLng? _selectedLocation;
  String _selectedAddress = '';
  bool _hasMapError = false;

  @override
  void initState() {
    super.initState();
    try {
      if (widget.initialLatitude != null && widget.initialLongitude != null) {
        _selectedLocation =
            LatLng(widget.initialLatitude!, widget.initialLongitude!);
      }
    } catch (e) {
      // Initial location setup failed
      _hasMapError = true;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konum Seç'),
        actions: [
          TextButton(
            onPressed: _selectedLocation != null ? _confirmSelection : null,
            child: const Text('Seç', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Stack(
        children: [
          _hasMapError
              ? _buildErrorWidget()
              : GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _selectedLocation ??
                        const LatLng(41.0082, 28.9784), // İstanbul
                    zoom: 10,
                  ),
                  onMapCreated: (controller) {
                    if (mounted) {
                      _controller = controller;
                    }
                  },
                  onTap: _onMapTapped,
                  markers: _selectedLocation != null
                      ? {
                          Marker(
                            markerId: const MarkerId('selected'),
                            position: _selectedLocation!,
                            infoWindow: InfoWindow(
                              title: 'Seçilen Konum',
                              snippet: _selectedAddress.isNotEmpty
                                  ? _selectedAddress
                                  : 'Lat: ${_selectedLocation!.latitude.toStringAsFixed(4)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                            ),
                          ),
                        }
                      : {},
                ),
          if (_selectedLocation == null)
            const Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Haritada bir noktaya dokunarak konum seçin',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'my_location',
            onPressed: _goToMyLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'city_center',
            onPressed: _goToCityCenter,
            child: const Icon(Icons.location_city),
          ),
        ],
      ),
    );
  }

  void _onMapTapped(LatLng location) {
    if (!mounted) return;
    try {
      setState(() {
        _selectedLocation = location;
        _selectedAddress =
            'Lat: ${location.latitude.toStringAsFixed(4)}, Lng: ${location.longitude.toStringAsFixed(4)}';
      });
    } catch (e) {
      // setState failed - widget disposed
    }
  }

  void _goToMyLocation() async {
    if (!mounted || _controller == null) return;
    try {
      // Basit şehir merkezi konumları
      final cityCenter = LatLng(41.0082, 28.9784); // İstanbul
      await _controller!.animateCamera(
        CameraUpdate.newLatLngZoom(cityCenter, 12),
      );
    } catch (e) {
      // Camera animation failed
    }
  }

  void _goToCityCenter() async {
    if (!mounted || _controller == null) return;
    try {
      // Türkiye merkezi
      final turkeyCenter = LatLng(39.9334, 32.8597); // Ankara
      await _controller!.animateCamera(
        CameraUpdate.newLatLngZoom(turkeyCenter, 6),
      );
    } catch (e) {
      // Camera animation failed
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text('Harita yüklenemedi'),
          const SizedBox(height: 8),
          const Text('Google Maps API key eksik veya geçersiz'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Geri Dön'),
          ),
        ],
      ),
    );
  }

  void _confirmSelection() {
    if (!mounted) return;
    if (_selectedLocation != null) {
      try {
        widget.onLocationSelected(
          _selectedLocation!.latitude,
          _selectedLocation!.longitude,
          _selectedAddress,
        );
        if (mounted) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        // Selection failed
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Konum seçilemedi: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
