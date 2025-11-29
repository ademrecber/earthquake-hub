import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../features/earthquake/domain/entities/earthquake_entity.dart';

class EarthquakeMarker {
  static Set<Marker> createMarkers(List<EarthquakeEntity> earthquakes) {
    return earthquakes.map((earthquake) => _createMarker(earthquake)).toSet();
  }

  static Marker _createMarker(EarthquakeEntity earthquake) {
    return Marker(
      markerId: MarkerId('earthquake_${earthquake.latitude}_${earthquake.longitude}_${earthquake.dateTime.millisecondsSinceEpoch}'),
      position: LatLng(earthquake.latitude, earthquake.longitude),
      icon: _getMarkerIcon(earthquake.magnitude),
      infoWindow: InfoWindow(
        title: 'M${earthquake.magnitude.toStringAsFixed(1)}',
        snippet: '${earthquake.location}\n${_formatDate(earthquake.dateTime)}',
      ),
      consumeTapEvents: true,
    );
  }

  static BitmapDescriptor _getMarkerIcon(double magnitude) {
    if (magnitude >= 7.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    } else if (magnitude >= 5.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    } else if (magnitude >= 4.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
    } else {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
  }

  static String _formatDate(DateTime dateTime) {
    // UTC saat dönüşümü - saat dilimi farkını düzelt
    final now = DateTime.now().toUtc();
    final earthquakeTime = dateTime.toUtc();
    final difference = now.difference(earthquakeTime);
    
    if (difference.inMinutes < 1) {
      return 'Az önce';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else {
      return '${difference.inDays} gün önce';
    }
  }

  static Color getMagnitudeColor(double magnitude) {
    if (magnitude >= 7.0) {
      return Colors.red;
    } else if (magnitude >= 5.0) {
      return Colors.orange;
    } else if (magnitude >= 4.0) {
      return Colors.yellow;
    } else {
      return Colors.green;
    }
  }
}