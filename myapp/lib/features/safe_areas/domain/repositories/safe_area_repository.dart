import '../entities/safe_area_entity.dart';

/// Safe Area Repository Interface
/// 
/// Defines the contract for fetching safe areas from various sources.
abstract class SafeAreaRepository {
  /// Get nearby safe areas based on user location
  /// 
  /// [latitude] and [longitude] are the user's current location
  /// [radiusKm] is the search radius in kilometers (default: 5 km)
  /// 
  /// Returns a list of safe areas sorted by distance (nearest first)
  Future<List<SafeAreaEntity>> getNearbySafeAreas({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  });

  /// Get safe areas by type
  /// 
  /// [types] can be: park, hospital, school, stadium, square, emergency_shelter
  Future<List<SafeAreaEntity>> getSafeAreasByType({
    required double latitude,
    required double longitude,
    required List<String> types,
    double radiusKm = 5.0,
  });
}

