import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
      if (kDebugMode) {
        debugPrint('🔍 [OpenStreetMap] Güvenli alanlar aranıyor: lat=$latitude, lng=$longitude, radius=${radiusKm}km');
      }

      // OPTIMIZED: Basitleştirilmiş query - sadece node'lar (way/relation çok yavaş)
      // Overpass API query for emergency assembly points, disaster shelters, parks, and cemeteries
      // emergency=assembly_point = official emergency gathering points
      // amenity=park = all parks (güvenli açık alanlar)
      // landuse=cemetery = cemeteries (open areas suitable for emergency assembly)
      final radiusMeters = (radiusKm * 1000).toInt();
      
      // OPTIMIZED: Sadece node'ları kullan (way/relation çok yavaş ve 504 hatası veriyor)
      // Daha küçük radius ile başla (3km), sonra genişlet
      final optimizedRadius = radiusMeters > 3000 ? 3000 : radiusMeters;
      
      final query = '''
[out:json][timeout:15];
(
  // Acil toplanma alanları (öncelikli)
  node["emergency"="assembly_point"](around:$optimizedRadius,$latitude,$longitude);
  
  // Afet barınakları (park olarak işaretlenmiş)
  node["amenity"="park"]["disaster_shelter"="yes"](around:$optimizedRadius,$latitude,$longitude);
  
  // Tüm parklar (güvenli açık alanlar) - limit 20
  node["amenity"="park"](around:$optimizedRadius,$latitude,$longitude);
  
  // Mezarlıklar (açık alanlar)
  node["landuse"="cemetery"](around:$optimizedRadius,$latitude,$longitude);
  node["amenity"="grave_yard"](around:$optimizedRadius,$latitude,$longitude);
);
out body;
''';

      if (kDebugMode) {
        debugPrint('📡 [OpenStreetMap] Overpass API çağrılıyor: ${ApiConfig.overpassApiBaseUrl}');
        debugPrint('📡 [OpenStreetMap] Query uzunluğu: ${query.length} karakter');
      }

      // Retry mekanizması - 3 deneme, alternatif sunucular
      DioException? lastError;
      final apiUrls = ApiConfig.overpassApiAlternatives;
      
      for (int attempt = 1; attempt <= 3; attempt++) {
        // Her denemede farklı sunucu dene (round-robin)
        final apiUrl = apiUrls[(attempt - 1) % apiUrls.length];
        
        try {
          if (kDebugMode && attempt > 1) {
            debugPrint('🔄 [OpenStreetMap] Deneme $attempt/3 - Sunucu: $apiUrl');
          }

          final response = await dio.post(
            apiUrl,
            data: query,
            options: Options(
              headers: {
                'Content-Type': 'text/plain',
                'Accept': 'application/json',
                'User-Agent': 'EarthquakeHub/1.0',
              },
              receiveTimeout: const Duration(seconds: 25), // Overpass API query timeout 15s, buffer ekle
              sendTimeout: const Duration(seconds: 10), // Gönderme timeout'u
            ),
          );

          if (kDebugMode) {
            debugPrint('📡 [OpenStreetMap] API yanıtı: status=${response.statusCode}');
          }

          if (response.statusCode == 200 && response.data != null) {
            final data = response.data as Map<String, dynamic>;
            final elements = data['elements'] as List<dynamic>? ?? [];

            if (kDebugMode) {
              debugPrint('📊 [OpenStreetMap] ${elements.length} element bulundu');
            }

            final entities = elements
                .map((element) => _mapOsmElementToEntity(
                      element as Map<String, dynamic>,
                      latitude,
                      longitude,
                    ))
                .where((entity) => entity != null)
                .cast<SafeAreaEntity>()
                .toList();

            if (kDebugMode) {
              debugPrint('✅ [OpenStreetMap] ${entities.length} güvenli alan eşleştirildi');
            }

            return entities;
          }

          if (kDebugMode) {
            debugPrint('⚠️ [OpenStreetMap] API yanıtı geçersiz: status=${response.statusCode}');
          }

          // 200 değilse retry yap
          if (response.statusCode != 200 && attempt < 3) {
            await Future.delayed(Duration(seconds: attempt * 2)); // Exponential backoff
            continue;
          }

          return [];
        } catch (e) {
          lastError = e is DioException ? e : null;
          
          if (kDebugMode) {
            debugPrint('❌ [OpenStreetMap] Deneme $attempt/3 hatası: $e');
          }

          // 504 Gateway Timeout veya timeout hatası ise retry yap
          if (attempt < 3 && (e is DioException && 
              (e.response?.statusCode == 504 || 
               e.type == DioExceptionType.receiveTimeout ||
               e.type == DioExceptionType.connectionTimeout ||
               e.type == DioExceptionType.sendTimeout))) {
            // Exponential backoff: 2s, 4s, 6s
            await Future.delayed(Duration(seconds: attempt * 2));
            continue;
          }

          // Son deneme veya retry edilemeyen hata
          if (attempt == 3) {
            if (kDebugMode) {
              debugPrint('❌ [OpenStreetMap] Tüm denemeler başarısız, boş liste döndürülüyor');
            }
            return [];
          }
        }
      }

      // Tüm denemeler başarısız
      if (kDebugMode) {
        debugPrint('❌ [OpenStreetMap] Tüm denemeler başarısız oldu');
        if (lastError != null) {
          debugPrint('❌ [OpenStreetMap] Son hata: ${lastError.message}');
        }
      }
      return [];
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [OpenStreetMap] Beklenmeyen hata: $e');
        debugPrint('📚 Stack trace: $stackTrace');
      }
      // Hata durumunda boş liste döndür (UI'da hata gösterme)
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
      final isPark = tags['amenity'] == 'park';
      final isCemetery = tags['landuse'] == 'cemetery' || tags['amenity'] == 'grave_yard';
      
      // Only process if it's a valid safe area type
      if (!isAssemblyPoint && !isDisasterShelterPark && !isPark && !isCemetery) {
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
      if (isDisasterShelterPark || isPark) {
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

