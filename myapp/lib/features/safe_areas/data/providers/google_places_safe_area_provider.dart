import 'package:flutter/foundation.dart';
import '../../domain/providers/safe_area_provider.dart';
import '../../domain/entities/safe_area_entity.dart';
import '../datasources/safe_area_google_places_datasource.dart';

/// Google Places Safe Area Provider
/// 
/// ÜCRETLİ - Sadece gerekirse kullanılır
/// Config'de disabled yaparak kolayca kapatılabilir
class GooglePlacesSafeAreaProvider implements SafeAreaProvider {
  final SafeAreaGooglePlacesDataSource _dataSource;
  final bool _enabled;

  GooglePlacesSafeAreaProvider({
    required SafeAreaGooglePlacesDataSource dataSource,
    bool enabled = false, // Varsayılan olarak kapalı (ücretli)
  })  : _dataSource = dataSource,
        _enabled = enabled;

  @override
  String get name => 'Google Places';

  @override
  bool get isEnabled => _enabled;

  @override
  Future<List<SafeAreaEntity>> getNearbySafeAreas({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    if (!isEnabled) {
      if (kDebugMode) {
        debugPrint('⚠️ [GooglePlacesProvider] Provider disabled (ücretli), skipping...');
      }
      return [];
    }

    try {
      if (kDebugMode) {
        debugPrint('📍 [GooglePlacesProvider] Yakındaki güvenli alanlar aranıyor...');
      }

      final areas = await _dataSource.getNearbyPlaces(
        latitude: latitude,
        longitude: longitude,
        types: ['park', 'cemetery'],
        radiusMeters: (radiusKm * 1000).toInt(),
      );

      if (kDebugMode) {
        debugPrint('✅ [GooglePlacesProvider] ${areas.length} alan bulundu');
      }

      return areas;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [GooglePlacesProvider] Hata: $e');
      }
      return [];
    }
  }
}

