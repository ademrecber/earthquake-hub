import '../entities/map_marker_entity.dart';

abstract class MapRepository {
  Future<List<MapMarkerEntity>> getEarthquakeMarkers({
    String? country,
    double? minMagnitude,
    double? userLatitude,
    double? userLongitude,
    double? radiusKm,
  });
}