import '../../domain/entities/safe_area_entity.dart';
import '../../domain/repositories/safe_area_repository.dart';
import '../datasources/safe_area_google_places_datasource.dart';
import '../datasources/safe_area_openstreetmap_datasource.dart';
import '../datasources/safe_area_local_datasource.dart';

/// Safe Area Repository Implementation
/// 
/// Combines multiple data sources (Google Places, OpenStreetMap, Local Cache)
/// to provide comprehensive safe area information.
class SafeAreaRepositoryImpl implements SafeAreaRepository {
  final SafeAreaGooglePlacesDataSource googlePlacesDataSource;
  final SafeAreaOpenStreetMapDataSource openStreetMapDataSource;
  final SafeAreaLocalDataSource localDataSource;

  SafeAreaRepositoryImpl({
    required this.googlePlacesDataSource,
    required this.openStreetMapDataSource,
    required this.localDataSource,
  });

  @override
  Future<List<SafeAreaEntity>> getNearbySafeAreas({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    try {
      // First, try to get from cache
      final cachedAreas = await localDataSource.getCachedSafeAreas(
        latitude: latitude,
        longitude: longitude,
      );

      if (cachedAreas.isNotEmpty) {
        // Return cached data immediately (for fast response) - limit to 5
        // Then fetch fresh data in background
        _fetchAndCacheFreshData(latitude, longitude, radiusKm);
        return cachedAreas.take(5).toList();
      }

      // No cache, fetch fresh data
      return await _fetchAndCacheFreshData(latitude, longitude, radiusKm);
    } catch (e) {
      // On error, try cache as fallback - limit to 5
      final cachedAreas = await localDataSource.getCachedSafeAreas(
        latitude: latitude,
        longitude: longitude,
      );
      return cachedAreas.take(5).toList();
    }
  }

  @override
  Future<List<SafeAreaEntity>> getSafeAreasByType({
    required double latitude,
    required double longitude,
    required List<String> types,
    double radiusKm = 5.0,
  }) async {
    final allAreas = await getNearbySafeAreas(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );

    // Filter by requested types
    return allAreas.where((area) => types.contains(area.type)).toList();
  }

  /// Fetch fresh data from all sources and cache it
  Future<List<SafeAreaEntity>> _fetchAndCacheFreshData(
    double latitude,
    double longitude,
    double radiusKm,
  ) async {
    final List<SafeAreaEntity> allAreas = [];
    final Set<String> seenIds = {}; // Prevent duplicates

    // Define safe area types to search - PARKS, CEMETERIES, and OPEN AREAS!
    // Park, cemetery = open areas suitable for emergency assembly
    // Stadium, square, hospital, school = NOT safe areas for earthquake
    final safeAreaTypes = ['park', 'cemetery'];

    // 1. Fetch from Google Places API (Primary source)
    try {
      final googlePlaces = await googlePlacesDataSource.getNearbyPlaces(
        latitude: latitude,
        longitude: longitude,
        types: safeAreaTypes,
        radiusMeters: (radiusKm * 1000).toInt(),
      );

      for (final area in googlePlaces) {
        if (!seenIds.contains(area.id)) {
          allAreas.add(area);
          seenIds.add(area.id);
        }
      }
    } catch (e) {
      // Google Places API failed, continue with other sources
    }

    // 2. Fetch from OpenStreetMap (Secondary source - emergency shelters)
    try {
      final osmShelters = await openStreetMapDataSource.getEmergencyShelters(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
      );

      for (final area in osmShelters) {
        if (!seenIds.contains(area.id)) {
          allAreas.add(area);
          seenIds.add(area.id);
        }
      }
    } catch (e) {
      // OpenStreetMap failed, continue
    }

    // Sort by distance (nearest first)
    allAreas.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    // Limit results to 5 nearest safe areas
    final limitedAreas = allAreas.take(5).toList();

    // Cache only the 5 nearest results (save storage)
    await localDataSource.cacheSafeAreas(
      latitude: latitude,
      longitude: longitude,
      safeAreas: limitedAreas,
    );

    return limitedAreas;
  }
}

