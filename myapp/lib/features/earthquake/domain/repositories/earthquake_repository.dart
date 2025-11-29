import '../entities/earthquake_entity.dart';

abstract class EarthquakeRepository {
  Future<List<EarthquakeEntity>> getEarthquakes({
    double? minMagnitude,
    double? maxDistance,
    int? limit,
    String? country,
    List<String>? networks,
  });
  
  Future<List<EarthquakeEntity>> getEarthquakesByLocation({
    required double latitude,
    required double longitude,
    required double radiusKm,
    double? minMagnitude,
  });
}