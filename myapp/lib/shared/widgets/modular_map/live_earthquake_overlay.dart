import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../features/earthquake/domain/entities/earthquake_entity.dart';
import 'package:dio/dio.dart';
import '../../../features/earthquake/data/datasources/earthquake_remote_datasource.dart';
import 'base_map_widget.dart';
import 'earthquake_marker.dart';
import 'distance_circles.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math';
import '../../../features/earthquake_alert/data/services/alert_criteria_storage.dart';

class LiveEarthquakeOverlay extends StatefulWidget {
  final double height;
  final bool showAlertCircles;
  final bool showWaveAnimation;
  final Function(EarthquakeEntity)? onEarthquakeSelected;

  const LiveEarthquakeOverlay({
    super.key,
    this.height = 400,
    this.showAlertCircles = true,
    this.showWaveAnimation = true,
    this.onEarthquakeSelected,
  });

  @override
  State<LiveEarthquakeOverlay> createState() => _LiveEarthquakeOverlayState();
}

class _LiveEarthquakeOverlayState extends State<LiveEarthquakeOverlay> {
  List<EarthquakeEntity> _earthquakes = [];
  Set<Marker> _markers = {};
  final Set<Circle> _circles = {};
  Set<Circle> _waveCircles = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEarthquakes();
    _loadAlertCircles();
  }

  Future<void> _loadEarthquakes() async {
    try {
      // Kullanıcı alert kriterlerini al
      final alertCriteria = await _getAlertCriteria();
      
      // Mevcut earthquake datasource kullan
      final datasource = EarthquakeRemoteDataSourceImpl(dio: Dio());

      // Kullanıcı ayarlarına göre depremler
      final earthquakes = await datasource.getEarthquakes(
        minMagnitude: alertCriteria.minMagnitude,
      );
      
      // Kullanıcı konumlarına göre filtrele
      final filteredEarthquakes = await _filterByUserLocations(earthquakes, alertCriteria);

      setState(() {
        _earthquakes = filteredEarthquakes;
        _markers = EarthquakeMarker.createMarkers(filteredEarthquakes);
        _isLoading = false;
      });
      
      // Otomatik yenileme (30 saniyede bir)
      _startAutoRefresh();

      // En son depremlerde dalga animasyonu
      if (widget.showWaveAnimation && filteredEarthquakes.isNotEmpty) {
        _showWaveForRecentEarthquake(filteredEarthquakes.first);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAlertCircles() async {
    if (!widget.showAlertCircles) return;

    final circles = await DistanceCircles.createAlertCircles();
    setState(() {
      _circles.addAll(circles);
    });
  }

  void _showWaveForRecentEarthquake(EarthquakeEntity earthquake) {
    // UTC saat dönüşümü - saat dilimi farkını düzelt
    final now = DateTime.now().toUtc();
    final earthquakeTime = earthquake.dateTime.toUtc();
    final timeDiff = now.difference(earthquakeTime);

    // Son 1 saatteki depremler için dalga göster
    if (timeDiff.inHours <= 1) {
      // Create wave circles directly
      final center = LatLng(earthquake.latitude, earthquake.longitude);
      final radius =
          earthquake.magnitude * 50 * 1000; // magnitude * 50km in meters

      setState(() {
        _waveCircles = {
          Circle(
            circleId: const CircleId('wave_1'),
            center: center,
            radius: radius,
            fillColor: Colors.red.withValues(alpha: 0.2),
            strokeColor: Colors.red.withValues(alpha: 0.5),
            strokeWidth: 3,
          ),
          if (radius > 10000)
            Circle(
              circleId: const CircleId('wave_2'),
              center: center,
              radius: radius * 0.7,
              fillColor: Colors.orange.withValues(alpha: 0.3),
              strokeColor: Colors.orange.withValues(alpha: 0.6),
              strokeWidth: 2,
            ),
        };
      });

      // Clear wave circles after animation duration
      Future.delayed(Duration(seconds: (earthquake.magnitude * 2).round()), () {
        if (mounted) {
          setState(() {
            _waveCircles.clear();
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          BaseMapWidget(
            markers: _markers,
            circles: {
              ..._circles,
              ..._waveCircles,
            },
            onTap: (LatLng position) {
              // Tıklanan konuma yakın deprem bul
              final nearbyEarthquake = _findNearbyEarthquake(position);
              if (nearbyEarthquake != null) {
                widget.onEarthquakeSelected?.call(nearbyEarthquake);
              }
            },
          ),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
          Positioned(
            top: 16,
            right: 16,
            child: _buildLegend(),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Büyüklük',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          _buildLegendItem('7.0+', Colors.red),
          _buildLegendItem('5.0-6.9', Colors.orange),
          _buildLegendItem('4.0-4.9', Colors.yellow),
          _buildLegendItem('3.0-3.9', Colors.green),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  EarthquakeEntity? _findNearbyEarthquake(LatLng position) {
    const threshold = 0.1; // ~11km

    for (final earthquake in _earthquakes) {
      final distance = _calculateDistance(
        position.latitude,
        position.longitude,
        earthquake.latitude,
        earthquake.longitude,
      );

      if (distance <= threshold) {
        return earthquake;
      }
    }
    return null;
  }

  // Haversine formülü ile gerçek mesafe hesaplama (km)
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371.0; // km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final double c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }
  
  double _toRadians(double degrees) => degrees * (pi / 180);
  
  // Kullanıcı alert kriterlerini al - AlertCriteriaStorage kullan (tutarlılık için)
  Future<dynamic> _getAlertCriteria() async {
    try {
      final criteria = await AlertCriteriaStorage.load();
      return {
        'minMagnitude': criteria.minMagnitude,
        'maxDistanceKm': criteria.maxDistanceKm,
      };
    } catch (e) {
      // Error getting criteria - fallback to default
      return {'minMagnitude': 3.0, 'maxDistanceKm': 100.0};
    }
  }
  
  // Kullanıcı konumlarına göre filtrele
  Future<List<EarthquakeEntity>> _filterByUserLocations(
    List<EarthquakeEntity> earthquakes, 
    dynamic criteria
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userLat = prefs.getDouble('user_latitude') ?? 41.0082; // İstanbul default
      final userLng = prefs.getDouble('user_longitude') ?? 28.9784;
      
      return earthquakes.where((eq) {
        final distance = _calculateRealDistance(
          userLat, userLng, eq.latitude, eq.longitude
        );
        return distance <= criteria['maxDistanceKm'];
      }).toList();
    } catch (e) {
      return earthquakes;
    }
  }
  
  // Gerçek mesafe hesaplama (Haversine)
  double _calculateRealDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final double dLat = (lat2 - lat1) * (3.14159 / 180);
    final double dLon = (lon2 - lon1) * (3.14159 / 180);
    
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (3.14159 / 180)) * cos(lat2 * (3.14159 / 180)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }
  
  // Otomatik yenileme
  Timer? _refreshTimer;
  
  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadEarthquakes();
      }
    });
  }
  
  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
