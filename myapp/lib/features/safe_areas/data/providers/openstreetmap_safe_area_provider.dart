import 'package:flutter/foundation.dart';
import '../../domain/providers/safe_area_provider.dart';
import '../../domain/entities/safe_area_entity.dart';
import '../datasources/safe_area_openstreetmap_datasource.dart';

/// OpenStreetMap Safe Area Provider
/// 
/// Ücretsiz ve açık kaynak - Google bağımlılığı yok!
class OpenStreetMapSafeAreaProvider implements SafeAreaProvider {
  final SafeAreaOpenStreetMapDataSource _dataSource;
  final bool _enabled;

  OpenStreetMapSafeAreaProvider({
    required SafeAreaOpenStreetMapDataSource dataSource,
    bool enabled = true,
  })  : _dataSource = dataSource,
        _enabled = enabled;

  @override
  String get name => 'OpenStreetMap';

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
        debugPrint('⚠️ [OpenStreetMapProvider] Provider disabled, skipping...');
      }
      return [];
    }

    try {
      if (kDebugMode) {
        debugPrint('📍 [OpenStreetMapProvider] Yakındaki güvenli alanlar aranıyor...');
      }

      final areas = await _dataSource.getEmergencyShelters(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
      );

      if (kDebugMode) {
        debugPrint('✅ [OpenStreetMapProvider] ${areas.length} alan bulundu');
      }

      return areas;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [OpenStreetMapProvider] Hata: $e');
      }
      return [];
    }
  }
}

