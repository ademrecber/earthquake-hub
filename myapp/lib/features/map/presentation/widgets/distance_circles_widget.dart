import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class DistanceCirclesWidget {
  static Set<Circle> buildCircles(LatLng? userLocation, bool showCircles) {
    if (!showCircles || userLocation == null) {
      return {};
    }

    return {
      Circle(
        circleId: const CircleId('100km'),
        center: userLocation,
        radius: 100000,
        strokeColor: Colors.blue,
        strokeWidth: 1,
        fillColor: Colors.blue.withValues(alpha: 0.1),
      ),
    };
  }
}