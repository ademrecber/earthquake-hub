import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/safe_area_entity.dart';

/// Local Data Source for Safe Areas
/// 
/// Caches safe areas locally for offline access
abstract class SafeAreaLocalDataSource {
  Future<List<SafeAreaEntity>> getCachedSafeAreas({
    required double latitude,
    required double longitude,
  });

  Future<void> cacheSafeAreas({
    required double latitude,
    required double longitude,
    required List<SafeAreaEntity> safeAreas,
  });

  Future<void> clearCache();
}

class SafeAreaLocalDataSourceImpl implements SafeAreaLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String _cacheKeyPrefix = 'safe_areas_cache_';
  static const String _cacheTimestampKeyPrefix = 'safe_areas_timestamp_';
  static const Duration _cacheExpiration = Duration(hours: 24); // Cache for 24 hours

  SafeAreaLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<List<SafeAreaEntity>> getCachedSafeAreas({
    required double latitude,
    required double longitude,
  }) async {
    try {
      // Create cache key based on location (rounded to ~1km precision)
      final cacheKey = _getCacheKey(latitude, longitude);
      final timestampKey = _getTimestampKey(latitude, longitude);

      final cachedJson = sharedPreferences.getString(cacheKey);
      final timestampStr = sharedPreferences.getString(timestampKey);

      if (cachedJson == null || timestampStr == null) {
        return [];
      }

      // Check if cache is expired
      final timestamp = DateTime.tryParse(timestampStr);
      if (timestamp == null ||
          DateTime.now().difference(timestamp) > _cacheExpiration) {
        // Cache expired, clear it
        await clearCacheForLocation(latitude, longitude);
        return [];
      }

      // Parse cached data
      final List<dynamic> jsonList = json.decode(cachedJson);
      return jsonList
          .map((json) => _fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> cacheSafeAreas({
    required double latitude,
    required double longitude,
    required List<SafeAreaEntity> safeAreas,
  }) async {
    try {
      final cacheKey = _getCacheKey(latitude, longitude);
      final timestampKey = _getTimestampKey(latitude, longitude);

      final jsonList = safeAreas.map((area) => _toJson(area)).toList();
      final jsonString = json.encode(jsonList);

      await sharedPreferences.setString(cacheKey, jsonString);
      await sharedPreferences.setString(
        timestampKey,
        DateTime.now().toIso8601String(),
      );
    } catch (e) {
      // Ignore cache errors
    }
  }

  @override
  Future<void> clearCache() async {
    try {
      final keys = sharedPreferences.getKeys();
      for (final key in keys) {
        if (key.startsWith(_cacheKeyPrefix) ||
            key.startsWith(_cacheTimestampKeyPrefix)) {
          await sharedPreferences.remove(key);
        }
      }
    } catch (e) {
      // Ignore clear errors
    }
  }

  /// Clear cache for specific location
  Future<void> clearCacheForLocation(double latitude, double longitude) async {
    try {
      final cacheKey = _getCacheKey(latitude, longitude);
      final timestampKey = _getTimestampKey(latitude, longitude);

      await sharedPreferences.remove(cacheKey);
      await sharedPreferences.remove(timestampKey);
    } catch (e) {
      // Ignore clear errors
    }
  }

  /// Get cache key for location (rounded to ~1km)
  String _getCacheKey(double lat, double lng) {
    // Round to ~1km precision (0.01 degrees ≈ 1km)
    final roundedLat = (lat * 100).round() / 100;
    final roundedLng = (lng * 100).round() / 100;
    return '$_cacheKeyPrefix${roundedLat}_$roundedLng';
  }

  /// Get timestamp key for location
  String _getTimestampKey(double lat, double lng) {
    final roundedLat = (lat * 100).round() / 100;
    final roundedLng = (lng * 100).round() / 100;
    return '$_cacheTimestampKeyPrefix${roundedLat}_$roundedLng';
  }

  /// Convert SafeAreaEntity to JSON
  Map<String, dynamic> _toJson(SafeAreaEntity entity) {
    return {
      'id': entity.id,
      'name': entity.name,
      'type': entity.type,
      'address': entity.address,
      'latitude': entity.latitude,
      'longitude': entity.longitude,
      'distanceKm': entity.distanceKm,
      'capacity': entity.capacity,
      'isOpen24h': entity.isOpen24h,
      'source': entity.source,
      'phoneNumber': entity.phoneNumber,
      'website': entity.website,
      'rating': entity.rating,
    };
  }

  /// Convert JSON to SafeAreaEntity
  SafeAreaEntity _fromJson(Map<String, dynamic> json) {
    return SafeAreaEntity(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceKm: (json['distanceKm'] as num).toDouble(),
      capacity: json['capacity'] as int?,
      isOpen24h: json['isOpen24h'] as bool? ?? true,
      source: json['source'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      website: json['website'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
    );
  }
}

