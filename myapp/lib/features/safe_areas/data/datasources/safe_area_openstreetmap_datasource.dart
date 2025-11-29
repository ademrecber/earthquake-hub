import 'dart:math' as math;
import 'package:dio/dio.dart';
import '../../../../core/config/api_config.dart';
import '../../domain/entities/safe_area_entity.dart';

/// OpenStreetMap Overpass API Data Source
/// 
/// Fetches emergency shelters from OpenStreetMap
abstract class SafeAreaOpenStreetMapDataSource {
  Future<List<SafeAreaEntity>> getEmergencyShelters({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  });
}

class SafeAreaOpenStreetMapDataSourceImpl
    implements SafeAreaOpenStreetMapDataSource {
  final Dio dio;

  SafeAreaOpenStreetMapDataSourceImpl({required this.dio});

  @override
  Future<List<SafeAreaEntity>> getEmergencyShelters({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    try {
      // Overpass API query for emergency assembly points, disaster shelters, and cemeteries
      // emergency=assembly_point = official emergency gathering points
      // amenity=park + disaster_shelter=yes = parks designated as disaster shelters
      // landuse=cemetery = cemeteries (open areas suitable for emergency assembly)
      final query = '''
[out:json][timeout:25];
(
  node["emergency"="assembly_point"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["emergency"="assembly_point"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  relation["emergency"="assembly_point"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="park"]["disaster_shelter"="yes"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="park"]["disaster_shelter"="yes"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  relation["amenity"="park"]["disaster_shelter"="yes"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["landuse"="cemetery"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["landuse"="cemetery"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  relation["landuse"="cemetery"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  node["amenity"="grave_yard"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  way["amenity"="grave_yard"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
  relation["amenity"="grave_yard"](around:${(radiusKm * 1000).toInt()},$latitude,$longitude);
);
out body;
>;
out skel qt;
''';

      final response = await dio.post(
        ApiConfig.overpassApiBaseUrl,
        data: query,
        options: Options(
          headers: {
            'Content-Type': 'text/plain',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final elements = data['elements'] as List<dynamic>? ?? [];

        return elements
            .map((element) => _mapOsmElementToEntity(
                  element as Map<String, dynamic>,
                  latitude,
                  longitude,
                ))
            .where((entity) => entity != null)
            .cast<SafeAreaEntity>()
            .toList();
      }

      return [];
    } catch (e) {
      // OpenStreetMap might not have data for Turkey, return empty list
      return [];
    }
  }

  /// Map OSM element to SafeAreaEntity
  SafeAreaEntity? _mapOsmElementToEntity(
    Map<String, dynamic> element,
    double userLat,
    double userLng,
  ) {
    try {
      final type = element['type'] as String?;
      final tags = element['tags'] as Map<String, dynamic>? ?? {};
      final lat = (element['lat'] as num?)?.toDouble();
      final lon = (element['lon'] as num?)?.toDouble();

      // For ways and relations, use center point if available
      final center = element['center'] as Map<String, dynamic>?;
      final finalLat = lat ?? (center?['lat'] as num?)?.toDouble();
      final finalLon = lon ?? (center?['lon'] as num?)?.toDouble();

      if (finalLat == null || finalLon == null) {
        return null;
      }

      // Determine type based on OSM tags
      final isAssemblyPoint = tags['emergency'] == 'assembly_point';
      final isDisasterShelterPark = tags['amenity'] == 'park' && tags['disaster_shelter'] == 'yes';
      final isCemetery = tags['landuse'] == 'cemetery' || tags['amenity'] == 'grave_yard';
      
      // Only process if it's a valid safe area type
      if (!isAssemblyPoint && !isDisasterShelterPark && !isCemetery) {
        return null;
      }

      final name = tags['name'] as String? ??
          tags['name:tr'] as String? ??
          (isAssemblyPoint 
              ? 'Acil Toplanma Alanı' 
              : isCemetery 
                  ? 'Mezarlık' 
                  : 'Güvenli Park');

      // STRICT FILTER: Exclude commercial places and private properties
      final nameLower = name.toLowerCase().trim();
      final excludedKeywords = [
        'nalbur',
        'tuhafiye',
        'market',
        'mağaza',
        'dükkan',
        'bağ evi',
        'bağevi',
        'villa',
        'konut',
        'residence',
        'site',
        'apartman',
        'restoran',
        'cafe',
        'okul',
        'hastane',
      ];

      // Check if name contains excluded keywords
      final hasExcludedKeyword = excludedKeywords.any((keyword) =>
          nameLower.contains(keyword));

      if (hasExcludedKeyword) {
        return null; // Skip commercial/private places
      }
      final address = tags['addr:full'] as String? ??
          tags['addr:street'] as String? ??
          tags['addr:city'] as String? ??
          'Adres bilgisi yok';

      // Calculate distance
      final distanceKm = _calculateDistance(userLat, userLng, finalLat, finalLon);

      final id = '${type}_${element['id']}';

      // Determine entity type
      String entityType;
      if (isDisasterShelterPark) {
        entityType = 'park';
      } else if (isCemetery) {
        entityType = 'cemetery';
      } else {
        entityType = 'emergency_shelter'; // assembly_point
      }

      return SafeAreaEntity(
        id: 'osm_$id',
        name: name,
        type: entityType,
        address: address,
        latitude: finalLat,
        longitude: finalLon,
        distanceKm: distanceKm,
        isOpen24h: true, // Emergency assembly points are always available
        source: 'openstreetmap',
        capacity: _parseCapacity(tags),
      );
    } catch (e) {
      return null;
    }
  }

  /// Parse capacity from OSM tags
  int? _parseCapacity(Map<String, dynamic> tags) {
    final capacityStr = tags['capacity'] as String?;
    if (capacityStr != null) {
      return int.tryParse(capacityStr);
    }
    return null;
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

