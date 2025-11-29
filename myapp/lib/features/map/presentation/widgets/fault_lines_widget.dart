import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';

class FaultLinesWidget {
  static Set<Polyline> getTurkeyFaultLines() {
    return {
      // Kuzey Anadolu Fay Hattı
      Polyline(
        polylineId: const PolylineId('north_anatolian_fault'),
        points: _northAnatolianFault,
        color: Colors.red,
        width: 4,
        patterns: [PatternItem.dash(15), PatternItem.gap(8)],
      ),
      // Doğu Anadolu Fay Hattı
      Polyline(
        polylineId: const PolylineId('east_anatolian_fault'),
        points: _eastAnatolianFault,
        color: Colors.orange,
        width: 3,
        patterns: [PatternItem.dash(12), PatternItem.gap(6)],
      ),
      // Ege Fay Sistemi
      Polyline(
        polylineId: const PolylineId('aegean_fault'),
        points: _aegeanFault,
        color: Colors.purple,
        width: 3,
        patterns: [PatternItem.dash(10), PatternItem.gap(5)],
      ),
    };
  }

  static const List<LatLng> _northAnatolianFault = [
    LatLng(40.7589, 29.9167), // İstanbul
    LatLng(40.8533, 30.3788), // Adapazarı
    LatLng(40.9128, 31.1561), // Düzce
    LatLng(40.6560, 32.0803), // Bolu
    LatLng(40.4906, 33.7844), // Çankırı
    LatLng(40.2181, 36.1611), // Tokat
    LatLng(39.9208, 39.8681), // Erzincan
  ];

  static const List<LatLng> _eastAnatolianFault = [
    LatLng(38.7312, 35.4787), // Kayseri
    LatLng(38.3552, 36.2348), // Malatya
    LatLng(37.8667, 37.3167), // Elazığ
    LatLng(37.5741, 40.2939), // Hakkari
  ];

  static const List<LatLng> _aegeanFault = [
    LatLng(38.4192, 27.1287), // İzmir
    LatLng(37.8444, 27.8458), // Denizli
    LatLng(37.0662, 28.0833), // Muğla
    LatLng(36.8969, 30.7133), // Antalya
  ];
}