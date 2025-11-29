import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../features/multi_location/data/services/multi_location_service.dart';
import '../../../features/multi_location/domain/repositories/multi_location_repository.dart';
import '../../../core/services/service_locator.dart';

class BaseMapWidget extends StatefulWidget {
  final Set<Marker> markers;
  final Set<Circle> circles;
  final Set<Polygon> polygons;
  final VoidCallback? onMapCreated;
  final Function(LatLng)? onTap;
  final double? initialZoom;
  final LatLng? initialCenter;

  const BaseMapWidget({
    super.key,
    this.markers = const {},
    this.circles = const {},
    this.polygons = const {},
    this.onMapCreated,
    this.onTap,
    this.initialZoom = 7.0,
    this.initialCenter,
  });

  @override
  State<BaseMapWidget> createState() => _BaseMapWidgetState();
}

class _BaseMapWidgetState extends State<BaseMapWidget> {
  GoogleMapController? _controller;
  LatLng _center = const LatLng(41.0082, 28.9784); // İstanbul default

  @override
  void initState() {
    super.initState();
    _loadActiveLocation();
  }

  Future<void> _loadActiveLocation() async {
    try {
      final service = MultiLocationService(sl<MultiLocationRepository>());
      final locations = await service.getActiveLocations();
      if (locations.isNotEmpty) {
        final activeLocation = locations.first;
        setState(() {
          _center = LatLng(activeLocation.latitude, activeLocation.longitude);
        });
      }
    } catch (e) {
      // Varsayılan İstanbul konumu kullan
    }
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      onMapCreated: (GoogleMapController controller) {
        _controller = controller;
        widget.onMapCreated?.call();
      },
      initialCameraPosition: CameraPosition(
        target: widget.initialCenter ?? _center,
        zoom: widget.initialZoom ?? 7.0,
      ),
      markers: widget.markers,
      circles: widget.circles,
      polygons: widget.polygons,
      onTap: widget.onTap,
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      zoomControlsEnabled: true,
      mapToolbarEnabled: false,
      compassEnabled: true,
      trafficEnabled: false,
      buildingsEnabled: true,
      indoorViewEnabled: false,
      mapType: MapType.normal,
    );
  }

  GoogleMapController? get controller => _controller;
}