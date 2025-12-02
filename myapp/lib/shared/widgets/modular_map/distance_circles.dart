import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../features/earthquake_alert/data/services/alert_criteria_storage.dart';
import '../../../features/multi_location/data/services/multi_location_service.dart';
import '../../../core/services/service_locator.dart';

class DistanceCircles {
  static Future<Set<Circle>> createAlertCircles() async {
    try {
      final service = sl<MultiLocationService>();
      final locations = await service.getActiveLocations();
      if (locations.isEmpty) return {};

      final activeLocation = locations.first;

      // Kullanıcının gerçek alert kriterlerini al (tutarlılık için)
      final alertCriteria = await AlertCriteriaStorage.load();

      return {
        Circle(
          circleId: const CircleId('alert_range'),
          center: LatLng(activeLocation.latitude, activeLocation.longitude),
          radius: alertCriteria.maxDistanceKm * 1000, // km to meters
          fillColor: Colors.red.withValues(alpha: 0.1),
          strokeColor: Colors.red.withValues(alpha: 0.3),
          strokeWidth: 2,
        ),
        Circle(
          circleId: const CircleId('warning_range'),
          center: LatLng(activeLocation.latitude, activeLocation.longitude),
          radius: (alertCriteria.maxDistanceKm * 0.5) * 1000, // Yarı mesafe
          fillColor: Colors.orange.withValues(alpha: 0.1),
          strokeColor: Colors.orange.withValues(alpha: 0.3),
          strokeWidth: 1,
        ),
      };
    } catch (e) {
      return {};
    }
  }

  static Set<Circle> createCustomCircles(LatLng center, List<double> radiusKm) {
    return radiusKm.asMap().entries.map((entry) {
      final index = entry.key;
      final radius = entry.value;

      return Circle(
        circleId: CircleId('circle_$index'),
        center: center,
        radius: radius * 1000, // km to meters
        fillColor: _getCircleColor(index).withValues(alpha: 0.1),
        strokeColor: _getCircleColor(index).withValues(alpha: 0.3),
        strokeWidth: 2,
      );
    }).toSet();
  }

  static Color _getCircleColor(int index) {
    final colors = [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue
    ];
    return colors[index % colors.length];
  }
}
