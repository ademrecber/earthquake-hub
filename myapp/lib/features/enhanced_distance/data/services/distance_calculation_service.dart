import 'dart:math';
import '../../domain/entities/nearby_earthquake_entity.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../../../core/utils/time_utils.dart';

class DistanceCalculationService {
  static const double earthRadius = 6371.0; // km

  static double calculateDistance(
    double lat1, double lon1, 
    double lat2, double lon2
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  static List<NearbyEarthquakeEntity> sortEarthquakesByDistance(
    List<EarthquakeEntity> earthquakes,
    double userLat,
    double userLon,
    {double? maxDistanceKm}
  ) {
    final nearbyEarthquakes = earthquakes.map((earthquake) {
      final distance = calculateDistance(
        userLat, userLon,
        earthquake.latitude, earthquake.longitude
      );

      return NearbyEarthquakeEntity(
        id: earthquake.id,
        magnitude: earthquake.magnitude,
        location: earthquake.location,
        timestamp: earthquake.dateTime,
        latitude: earthquake.latitude,
        longitude: earthquake.longitude,
        distanceKm: distance,
        riskLevel: _calculateRiskLevel(earthquake.magnitude, distance),
        isRecent: _isRecent(earthquake.dateTime),
      );
    }).toList();

    // Mesafe filtresi
    if (maxDistanceKm != null) {
      nearbyEarthquakes.removeWhere((e) => e.distanceKm > maxDistanceKm);
    }

    // Mesafeye göre sırala
    nearbyEarthquakes.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    
    return nearbyEarthquakes;
  }

  static String _calculateRiskLevel(double magnitude, double distance) {
    if (magnitude >= 5.0 && distance <= 50) return 'high';
    if (magnitude >= 4.0 && distance <= 100) return 'medium';
    if (magnitude >= 3.0 && distance <= 200) return 'low';
    return 'minimal';
  }

  static bool _isRecent(DateTime timestamp) {
    return TimeUtils.isRecent(timestamp, hoursThreshold: 24);
  }

  static double _toRadians(double degree) {
    return degree * (pi / 180);
  }

  static List<NearbyEarthquakeEntity> getTopNearestEarthquakes(
    List<NearbyEarthquakeEntity> earthquakes,
    {int limit = 10}
  ) {
    final sorted = List<NearbyEarthquakeEntity>.from(earthquakes);
    sorted.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return sorted.take(limit).toList();
  }

  static Map<String, List<NearbyEarthquakeEntity>> groupByDistance(
    List<NearbyEarthquakeEntity> earthquakes
  ) {
    final groups = <String, List<NearbyEarthquakeEntity>>{
      '0-10 km': [],
      '10-50 km': [],
      '50-100 km': [],
      '100+ km': [],
    };

    for (final earthquake in earthquakes) {
      if (earthquake.distanceKm <= 10) {
        groups['0-10 km']!.add(earthquake);
      } else if (earthquake.distanceKm <= 50) {
        groups['10-50 km']!.add(earthquake);
      } else if (earthquake.distanceKm <= 100) {
        groups['50-100 km']!.add(earthquake);
      } else {
        groups['100+ km']!.add(earthquake);
      }
    }

    return groups;
  }
}