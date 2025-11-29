import 'dart:math' as math;
import 'package:dio/dio.dart';
import '../../../../core/config/api_config.dart';
import '../../domain/entities/safe_area_entity.dart';

/// Google Places API Data Source
/// 
/// Fetches safe areas from Google Places API
abstract class SafeAreaGooglePlacesDataSource {
  Future<List<SafeAreaEntity>> getNearbyPlaces({
    required double latitude,
    required double longitude,
    required List<String> types,
    int radiusMeters = 5000,
  });
}

class SafeAreaGooglePlacesDataSourceImpl
    implements SafeAreaGooglePlacesDataSource {
  final Dio dio;

  SafeAreaGooglePlacesDataSourceImpl({required this.dio});

  @override
  Future<List<SafeAreaEntity>> getNearbyPlaces({
    required double latitude,
    required double longitude,
    required List<String> types,
    int radiusMeters = 5000,
  }) async {
    try {
      final List<SafeAreaEntity> allPlaces = [];

      // Google Places API supports multiple types, but we'll search each type separately
      // to get better results
      for (final type in types) {
        try {
          final places = await _searchPlacesByType(
            latitude: latitude,
            longitude: longitude,
            type: type,
            radiusMeters: radiusMeters,
          );
          allPlaces.addAll(places);
        } catch (e) {
          // Continue with other types if one fails
          continue;
        }
      }

      return allPlaces;
    } catch (e) {
      return [];
    }
  }

  /// Search places by type using Google Places API Nearby Search
  Future<List<SafeAreaEntity>> _searchPlacesByType({
    required double latitude,
    required double longitude,
    required String type,
    required int radiusMeters,
  }) async {
    try {
      final url = '${ApiConfig.googlePlacesBaseUrl}/nearbysearch/json';

      final params = {
        'location': '$latitude,$longitude',
        'radius': radiusMeters.toString(),
        'type': _mapTypeToGooglePlacesType(type),
        'key': ApiConfig.googlePlacesApiKey,
        'language': 'tr', // Turkish language
      };

      final response = await dio.get(
        url,
        queryParameters: params,
        options: Options(
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];

        return results
            .map((place) => _mapGooglePlaceToEntity(
                  place as Map<String, dynamic>,
                  latitude,
                  longitude,
                  type,
                ))
            .where((entity) => entity != null)
            .cast<SafeAreaEntity>()
            .toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  /// Map our type to Google Places API type
  /// Parks and cemeteries - open areas suitable for emergency assembly
  String _mapTypeToGooglePlacesType(String type) {
    switch (type) {
      case 'park':
        return 'park';
      case 'cemetery':
        return 'cemetery';
      default:
        return 'park';
    }
  }

  /// Map Google Places API response to SafeAreaEntity
  SafeAreaEntity? _mapGooglePlaceToEntity(
    Map<String, dynamic> place,
    double userLat,
    double userLng,
    String type,
  ) {
    try {
      final geometry = place['geometry'] as Map<String, dynamic>?;
      final location = geometry?['location'] as Map<String, dynamic>?;
      final lat = (location?['lat'] as num?)?.toDouble();
      final lng = (location?['lng'] as num?)?.toDouble();

      if (lat == null || lng == null) {
        return null;
      }

      final placeId = place['place_id'] as String? ?? '';
      final name = place['name'] as String? ?? 'Bilinmeyen';
      final address = place['vicinity'] as String? ?? place['formatted_address'] as String? ?? 'Adres bilgisi yok';
      final rating = (place['rating'] as num?)?.toDouble();
      final openingHours = place['opening_hours'] as Map<String, dynamic>?;
      final isOpen24h = openingHours?['open_now'] as bool? ?? true;

      // STRICT FILTER: Only allow parks and similar open areas
      // Exclude all commercial places, private properties, buildings
      final nameLower = name.toLowerCase().trim();
      
      // ALLOWED keywords - must contain at least one of these
      final allowedKeywords = [
        'park',
        'koru',
        'bahçe',
        'meydan',
        'alan',
        'açık alan',
        'toplanma',
        'güvenli alan',
        'afet',
        'acil',
        'mezarlık',
        'kabristan',
        'şehitlik',
        'mezarlığı',
        'kabristanı',
        'açık',
        'boş alan',
      ];
      
      // Check if name contains allowed keywords
      final hasAllowedKeyword = allowedKeywords.any((keyword) =>
          nameLower.contains(keyword));
      
      // EXCLUDED keywords - must NOT contain any of these
      final excludedKeywords = [
        'bağ evi',
        'bağevi',
        'villa',
        'konut',
        'residence',
        'site',
        'apartman',
        'rezidans',
        'ev satış',
        'emlak',
        'gayrimenkul',
        'nalbur',
        'tuhafiye',
        'market',
        'mağaza',
        'dükkan',
        'dükkanı',
        'satış',
        'ticaret',
        'iş merkezi',
        'avm',
        'alışveriş',
        'restoran',
        'cafe',
        'kafe',
        'lokanta',
        'okul',
        'hastane',
        'üniversite',
        'fabrika',
        'sanayi',
        'otopark',
        'garaj',
        'stadyum', // Stadyumlar kapalı olabilir
        'spor salonu',
        'fitness',
        'gym',
      ];

      // Check if name contains excluded keywords
      final hasExcludedKeyword = excludedKeywords.any((keyword) =>
          nameLower.contains(keyword));

      // STRICT: Must have allowed keyword AND NOT have excluded keyword
      if (!hasAllowedKeyword || hasExcludedKeyword) {
        return null; // Skip non-park places
      }

      // Calculate distance
      final distanceKm = _calculateDistance(userLat, userLng, lat, lng);

      return SafeAreaEntity(
        id: 'google_places_$placeId',
        name: name,
        type: type,
        address: address,
        latitude: lat,
        longitude: lng,
        distanceKm: distanceKm,
        isOpen24h: isOpen24h,
        source: 'google_places',
        rating: rating,
      );
    } catch (e) {
      return null;
    }
  }

  /// Calculate distance between two coordinates (Haversine formula)
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371.0; // km

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * (3.141592653589793 / 180);
  }
}

