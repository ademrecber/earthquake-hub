import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapStyleHelper {
  static String? getMapStyle(MapType mapType) {
    if (mapType == MapType.satellite) {
      // NOT: "locality" feature type artık desteklenmiyor, kaldırıldı
      // Sadece desteklenen feature type'lar kullanılıyor
      return '''
      [
        {
          "featureType": "administrative",
          "elementType": "labels",
          "stylers": [{"visibility": "on"}]
        },
        {
          "featureType": "poi",
          "elementType": "labels",
          "stylers": [{"visibility": "on"}]
        }
      ]
      ''';
    }
    return null;
  }
}