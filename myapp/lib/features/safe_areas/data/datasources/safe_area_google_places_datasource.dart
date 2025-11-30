import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
      if (kDebugMode) {
        debugPrint('🔍 [GooglePlaces] Yakındaki yerler aranıyor: lat=$latitude, lng=$longitude, types=$types, radius=$radiusMeters m');
      }
      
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
          
          if (kDebugMode) {
            debugPrint('✅ [GooglePlaces] $type tipinden ${places.length} yer bulundu');
          }
          
          allPlaces.addAll(places);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('❌ [GooglePlaces] $type tipi için hata: $e');
          }
          // Continue with other types if one fails
          continue;
        }
      }

      if (kDebugMode) {
        debugPrint('📊 [GooglePlaces] Toplam ${allPlaces.length} yer bulundu');
      }

      return allPlaces;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [GooglePlaces] Genel hata: $e');
      }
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

      // Google Places API: 'type' parametresi deprecated, 'types' array kullanılmalı
      // Ancak eski API'de hala 'type' çalışıyor, ama 'types' array daha iyi
      final googleType = _mapTypeToGooglePlacesType(type);
      
      // Önce 'type' ile dene (eski API uyumluluğu için)
      // Eğer sonuç gelmezse 'types' array veya 'keyword' ile dene
      final params = {
        'location': '$latitude,$longitude',
        'radius': radiusMeters.toString(),
        'type': googleType, // Eski API için 'type' kullan
        'key': ApiConfig.googlePlacesApiKey,
        'language': 'tr', // Turkish language
      };

      if (kDebugMode) {
        debugPrint('📡 [GooglePlaces] API çağrısı: url=$url');
        debugPrint('📡 [GooglePlaces] Params: $params');
      }

      final response = await dio.get(
        url,
        queryParameters: params,
        options: Options(
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      if (kDebugMode) {
        debugPrint('📡 [GooglePlaces] API yanıtı: status=${response.statusCode}');
        if (response.data != null) {
          final data = response.data as Map<String, dynamic>;
          debugPrint('📡 [GooglePlaces] Response data keys: ${data.keys.toList()}');
          if (data.containsKey('error_message')) {
            debugPrint('❌ [GooglePlaces] API Error: ${data['error_message']}');
          }
          if (data.containsKey('status')) {
            debugPrint('📡 [GooglePlaces] API Status: ${data['status']}');
          }
        }
      }

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        
        if (kDebugMode) {
          debugPrint('✅ [GooglePlaces] ${results.length} sonuç alındı');
          if (results.isNotEmpty) {
            debugPrint('📋 [GooglePlaces] İlk sonuç: ${results.first}');
          } else {
            // Eğer sonuç yoksa, API yanıtını detaylı log'la
            debugPrint('⚠️ [GooglePlaces] Sonuç yok!');
            debugPrint('📡 [GooglePlaces] API Status: ${data['status']}');
            if (data.containsKey('error_message')) {
              debugPrint('❌ [GooglePlaces] API Error: ${data['error_message']}');
            }
            if (data.containsKey('next_page_token')) {
              debugPrint('📄 [GooglePlaces] Next page token var (daha fazla sonuç olabilir)');
            }
          }
        }

        final entities = results
            .map((place) => _mapGooglePlaceToEntity(
                  place as Map<String, dynamic>,
                  latitude,
                  longitude,
                  type,
                ))
            .where((entity) => entity != null)
            .cast<SafeAreaEntity>()
            .toList();
            
        if (kDebugMode) {
          debugPrint('✅ [GooglePlaces] ${entities.length} entity parse edildi (${results.length} sonuçtan)');
          if (results.length > entities.length) {
            debugPrint('⚠️ [GooglePlaces] ${results.length - entities.length} sonuç filtrelendi (güvenli alan değil)');
          }
        }
        
        return entities;
      } else {
        if (kDebugMode) {
          debugPrint('⚠️ [GooglePlaces] Beklenmeyen yanıt: status=${response.statusCode}');
        }
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  /// Map our type to Google Places API type
  /// Parks and cemeteries - open areas suitable for emergency assembly
  /// Note: Google Places API supports multiple types, we'll use the most appropriate ones
  String _mapTypeToGooglePlacesType(String type) {
    switch (type) {
      case 'park':
        // Google Places API'de park için: 'park', 'amusement_park', 'stadium' gibi tipler var
        // Ancak sadece 'park' kullanıyoruz - açık alanlar için
        return 'park';
      case 'cemetery':
        // Google Places API'de mezarlık için: 'cemetery' veya 'funeral_home'
        // Ancak 'cemetery' daha uygun - açık alanlar için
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

      // Google Places API'den gelen sonuçlar zaten 'type' parametresine göre filtrelenmiş
      // Ancak yine de bazı özel durumları kontrol edelim
      final nameLower = name.toLowerCase().trim();
      
      // EXCLUDED keywords - kesinlikle güvenli alan OLMAYAN yerler
      // Bu filtreleme sadece açıkça uygun olmayan yerleri filtreler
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
        'fitness',
        'gym',
      ];

      // Check if name contains excluded keywords
      final hasExcludedKeyword = excludedKeywords.any((keyword) =>
          nameLower.contains(keyword));

      // Sadece açıkça uygun olmayan yerleri filtrele
      // Google Places API zaten park/mezarlık tipinde arama yapıyor
      if (hasExcludedKeyword) {
        if (kDebugMode) {
          debugPrint('⚠️ [GooglePlaces] Filtrelendi (excluded keyword): $name');
        }
        return null; // Skip excluded places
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

