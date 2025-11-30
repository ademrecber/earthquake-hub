import 'package:flutter/foundation.dart';
import '../../../earthquake/data/models/earthquake_model.dart';
import '../../../enhanced_distance/data/services/distance_calculation_service.dart';
import '../../../enhanced_distance/domain/entities/nearby_earthquake_entity.dart';
import '../../../earthquake/domain/repositories/earthquake_repository.dart';
import '../../../../core/services/service_locator.dart';

/// Dashboard deprem veri servisi
class DashboardEarthquakeService {
  /// Yakındaki depremleri yükle
  Future<List<NearbyEarthquakeEntity>> loadNearbyEarthquakes(
    double lat,
    double lng,
  ) async {
    try {
      if (kDebugMode) {
        debugPrint('🔍 [Dashboard] Yakındaki depremler yükleniyor: lat=$lat, lng=$lng');
      }
      
      // DISABLED: Firestore kaldırıldı - Supabase'e geçiş yaptık
      // EarthquakeRepository kullanarak API'den veri çek
      final repository = sl<EarthquakeRepository>();
      
      // EMSC kullan (Türkiye için daha hızlı ve güncel)
      // Konum bazlı sorgu kullan (daha verimli)
      final earthquakes = await repository.getEarthquakesByLocation(
        latitude: lat,
        longitude: lng,
        radiusKm: 200.0, // 200km yarıçap
        minMagnitude: 2.0,
      );
      
      // Eğer EMSC'den veri gelmediyse, genel sorgu yap (tüm kaynaklar)
      if (earthquakes.isEmpty) {
        if (kDebugMode) {
          debugPrint('⚠️ [Dashboard] Konum bazlı sorgu boş, genel sorgu deneniyor...');
        }
        
        final allEarthquakes = await repository.getEarthquakes(
          minMagnitude: 2.0,
          limit: 100,
        );
        
        // Client-side mesafe filtreleme
        final filtered = allEarthquakes.where((eq) {
          final distance = DistanceCalculationService.calculateDistance(
            lat, lng, eq.latitude, eq.longitude,
          );
          return distance <= 200.0;
        }).toList();
        
        if (kDebugMode) {
          debugPrint('📊 [Dashboard] Genel sorgudan ${filtered.length} deprem filtrelendi');
        }
        
        final earthquakeModels = filtered
            .map((entity) => EarthquakeModel.fromEntity(entity))
            .toList();

        final nearbyEarthquakes =
            DistanceCalculationService.sortEarthquakesByDistance(
          earthquakeModels,
          lat,
          lng,
          maxDistanceKm: 200,
        );

        if (kDebugMode) {
          debugPrint('✅ [Dashboard] ${nearbyEarthquakes.length} yakındaki deprem filtrelendi (genel sorgu)');
        }

        return nearbyEarthquakes.take(5).toList();
      }

      if (kDebugMode) {
        debugPrint('📊 [Dashboard] ${earthquakes.length} deprem bulundu');
      }

      final earthquakeModels = earthquakes
          .map((entity) => EarthquakeModel.fromEntity(entity))
          .toList();

      final nearbyEarthquakes =
          DistanceCalculationService.sortEarthquakesByDistance(
        earthquakeModels,
        lat,
        lng,
        maxDistanceKm: 200,
      );

      if (kDebugMode) {
        debugPrint('✅ [Dashboard] ${nearbyEarthquakes.length} yakındaki deprem filtrelendi');
      }

      // Limit to 5 nearest earthquakes
      return nearbyEarthquakes.take(5).toList();
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [Dashboard] Yakındaki depremler yüklenirken hata: $e');
        debugPrint('📚 Stack trace: $stackTrace');
      }
      // Hata durumunda boş liste döndür
      return [];
    }
  }
}

