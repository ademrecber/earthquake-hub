import 'package:flutter/foundation.dart';
import '../../domain/entities/safe_area_entity.dart';
import '../../domain/repositories/safe_area_repository.dart';
import '../../domain/providers/safe_area_provider.dart';
import '../../core/safe_area_config.dart';
import '../datasources/safe_area_local_datasource.dart';

/// Safe Area Repository Implementation
/// 
/// MODÜLER YAPI: Provider'ları config'den alır
/// İleride Google Maps'i kaldırıp OpenStreetMap'e geçmek isterseniz,
/// sadece SafeAreaConfig'i değiştirmeniz yeterli - kod değişikliği yok!
class SafeAreaRepositoryImpl implements SafeAreaRepository {
  final List<SafeAreaProvider> _providers;
  final SafeAreaLocalDataSource localDataSource;

  SafeAreaRepositoryImpl({
    required List<SafeAreaProvider> providers,
    required this.localDataSource,
  }) : _providers = providers;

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
      final freshAreas = await _fetchAndCacheFreshData(latitude, longitude, radiusKm);
      
      // If no fresh data, return empty list (don't show error)
      return freshAreas;
    } catch (e) {
      // On error, try cache as fallback - limit to 5
      try {
        final cachedAreas = await localDataSource.getCachedSafeAreas(
          latitude: latitude,
          longitude: longitude,
        );
        return cachedAreas.take(5).toList();
      } catch (cacheError) {
        // Both fresh and cache failed - return empty list
        return [];
      }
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
    if (kDebugMode) {
      debugPrint('🔍 [SafeAreas] Yakındaki güvenli alanlar aranıyor: lat=$latitude, lng=$longitude, radius=$radiusKm km');
    }
    
    final List<SafeAreaEntity> allAreas = [];
    final Set<String> seenIds = {}; // Prevent duplicates

    // MODÜLER: Tüm aktif provider'ları paralel olarak çağır
    // Config'den hangi provider'ların aktif olduğu belirlenir
    if (kDebugMode) {
      debugPrint('📋 [SafeAreas] ${_providers.length} provider kullanılacak');
      SafeAreaConfig.printConfig();
    }

    // Aktif provider'ları paralel olarak çağır
    final providerFutures = _providers
        .where((provider) => provider.isEnabled)
        .map((provider) => provider.getNearbySafeAreas(
              latitude: latitude,
              longitude: longitude,
              radiusKm: radiusKm,
            ));

    if (providerFutures.isEmpty) {
      if (kDebugMode) {
        debugPrint('⚠️ [SafeAreas] Hiç aktif provider yok!');
      }
      return [];
    }

    // Tüm provider'lardan sonuçları al (paralel)
    final providerResults = await Future.wait(providerFutures);

    // Sonuçları birleştir (duplicate kontrolü ile)
    for (final areas in providerResults) {
      for (final area in areas) {
        if (!seenIds.contains(area.id)) {
          allAreas.add(area);
          seenIds.add(area.id);
        }
      }
    }

    if (kDebugMode) {
      debugPrint('✅ [SafeAreas] Toplam ${allAreas.length} benzersiz alan bulundu (${providerResults.length} provider\'dan)');
    }

    // Sort by distance (nearest first)
    allAreas.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    // Limit results to 5 nearest safe areas
    final limitedAreas = allAreas.take(5).toList();

    if (kDebugMode) {
      debugPrint('📊 [SafeAreas] Toplam ${limitedAreas.length} güvenli alan bulundu');
    }

    // Cache only the 5 nearest results (save storage)
    try {
      await localDataSource.cacheSafeAreas(
        latitude: latitude,
        longitude: longitude,
        safeAreas: limitedAreas,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [SafeAreas] Cache kaydetme hatası: $e');
      }
    }

    return limitedAreas;
  }
}

