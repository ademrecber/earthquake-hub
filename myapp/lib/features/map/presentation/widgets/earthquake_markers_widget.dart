import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class EarthquakeMarkersWidget {
  static Set<Marker> buildMarkers(List<dynamic> earthquakes, Function(dynamic) onMarkerTap) {
    final markers = <Marker>{};
    
    for (final earthquake in earthquakes) {
      // UTC saat dönüşümü - saat dilimi farkını düzelt
      final now = DateTime.now().toUtc();
      final earthquakeTime = (earthquake.timestamp ?? earthquake.dateTime ?? DateTime.now()).toUtc();
      final timeDiff = now.difference(earthquakeTime);
      
      String timeText;
      if (timeDiff.inMinutes < 1) {
        timeText = 'Az önce';
      } else if (timeDiff.inMinutes < 60) {
        timeText = '${timeDiff.inMinutes} dk önce';
      } else if (timeDiff.inHours < 24) {
        timeText = '${timeDiff.inHours} saat önce';
      } else {
        timeText = '${timeDiff.inDays} gün önce';
      }
      
      markers.add(
        Marker(
          markerId: MarkerId(earthquake.id),
          position: LatLng(earthquake.latitude, earthquake.longitude),
          infoWindow: InfoWindow(
            title: '🌍 ${earthquake.title}',
            snippet: '📊 ${earthquake.magnitude} • 🕰️ $timeText\n📍 ${earthquake.location}',
          ),
          icon: _getMarkerIcon(earthquake.magnitude),
          onTap: () => onMarkerTap(earthquake),
        ),
      );
    }
    
    return markers;
  }

  static BitmapDescriptor _getMarkerIcon(double magnitude) {
    if (magnitude >= 6.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    } else if (magnitude >= 5.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    } else if (magnitude >= 4.0) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
    } else {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
  }

  static Color getMarkerColor(double magnitude) {
    if (magnitude >= 6.0) {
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