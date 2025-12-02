import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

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
  bool _permissionGranted = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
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

  Future<void> _checkPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (mounted) {
        setState(() {
          _permissionGranted = permission == LocationPermission.whileInUse || 
                               permission == LocationPermission.always;
        });
      }
    } catch (e) {
      debugPrint('Permission check error: $e');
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
                        const LatLng(39.9334, 32.8597), // Türkiye Merkezi (Ankara)
                    zoom: 6, // Daha geniş bir açı ile başla
                  ),
                  onMapCreated: (controller) {
                    if (mounted) {
                      _controller = controller;
                      // Harita yüklendiğinde kullanıcının konumuna git (varsa)
                      _goToMyLocation();
                    }
                  },
                  myLocationEnabled: _permissionGranted, // İzin varsa göster
                  myLocationButtonEnabled: _permissionGranted, // İzin varsa göster
                  mapToolbarEnabled: false,
                  compassEnabled: true,
                  zoomControlsEnabled: true,
                  rotateGesturesEnabled: true,
                  scrollGesturesEnabled: true,
                  tiltGesturesEnabled: false,
                  minMaxZoomPreference: const MinMaxZoomPreference(3, 20), // Zoom limitleri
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
          if (!_permissionGranted)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Card(
                color: Colors.orange.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: const Text(
                          'Konum izni verilmediği için harita konumunuzu gösteremeyebilir.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: _checkPermission,
                        child: const Text('İzin Ver'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _goToMyLocation() async {
    try {
      // İzin yoksa konum almaya çalışma
      if (!_permissionGranted) return;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5), // Timeout ekle
        ),
      );

      if (mounted && _controller != null) {
        _controller!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            15,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
      // Konum alınamazsa varsayılan konumu kullanmaya devam et
    }
  }

  void _onMapTapped(LatLng position) {
    setState(() {
      _selectedLocation = position;
      _selectedAddress = ''; // Adresi sıfırla, geocoding yapılabilir
    });
  }

  void _confirmSelection() {
    if (_selectedLocation != null) {
      widget.onLocationSelected(
        _selectedLocation!.latitude,
        _selectedLocation!.longitude,
        _selectedAddress,
      );
      Navigator.pop(context);
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          const Text('Harita yüklenirken bir hata oluştu.'),
          TextButton(
            onPressed: () {
              setState(() {
                _hasMapError = false;
              });
            },
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }
}
