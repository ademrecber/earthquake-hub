import 'package:flutter/foundation.dart';
import '../../../earthquake/data/models/earthquake_model.dart';
import '../../../enhanced_distance/data/services/distance_calculation_service.dart';
import '../../../enhanced_distance/domain/entities/nearby_earthquake_entity.dart';
import '../../../earthquake/domain/repositories/earthquake_repository.dart';
import '../../../earthquake_alert/data/services/alert_criteria_storage.dart';
import '../../../../core/services/service_locator.dart';

/// Dashboard deprem veri servisi
class DashboardEarthquakeService {
  /// Yakındaki depremleri yükle
  /// Sadece kullanıcının settings'teki mesafe kriterine göre filtreler (büyüklük filtresi yok)
  /// Seçili konumdaki tüm geçmiş depremleri dinamik olarak getirir
  Future<List<NearbyEarthquakeEntity>> loadNearbyEarthquakes(
    double lat,
    double lng,
  ) async {
    try {
      // Kullanıcının alert kriterlerinden sadece maxDistanceKm'i al
      // Büyüklük filtresi kullanılmıyor - tüm depremler getirilecek
      final criteria = await AlertCriteriaStorage.load();
      final maxDistanceKm = criteria.maxDistanceKm; // Kullanıcının seçtiği mesafe
      
      // Büyüklük filtresi yok - tüm depremler için minimum değer (1.0)
      const minMagnitude = 1.0;
      
      if (kDebugMode) {
        debugPrint('🔍 [Dashboard] Yakındaki depremler yükleniyor: lat=$lat, lng=$lng');
        debugPrint('📏 [Dashboard] Kullanıcı kriterleri: maxDistance=${maxDistanceKm}km (büyüklük filtresi yok)');
      }
      
      // DISABLED: Firestore kaldırıldı - Supabase'e geçiş yaptık
      // EarthquakeRepository kullanarak API'den veri çek
      final repository = sl<EarthquakeRepository>();
      
      // Daha fazla veri çekmek için limit artırıldı (geçmiş depremler için)
      // EMSC kullan (Türkiye için daha hızlı ve güncel)
      // Konum bazlı sorgu kullan (daha verimli)
      final earthquakes = await repository.getEarthquakesByLocation(
        latitude: lat,
        longitude: lng,
        radiusKm: maxDistanceKm, // Kullanıcının seçtiği mesafe
        minMagnitude: minMagnitude, // Minimum büyüklük (tüm depremler için)
      );
      
      // Eğer EMSC'den veri gelmediyse, genel sorgu yap (tüm kaynaklar)
      if (earthquakes.isEmpty) {
        if (kDebugMode) {
          debugPrint('⚠️ [Dashboard] Konum bazlı sorgu boş, genel sorgu deneniyor...');
        }
        
        // Daha fazla geçmiş deprem için limit artırıldı
        final allEarthquakes = await repository.getEarthquakes(
          minMagnitude: minMagnitude, // Minimum büyüklük (tüm depremler için)
          limit: 500, // Geçmiş depremler için daha fazla veri
        );
        
        // Client-side mesafe filtreleme - sadece kullanıcının seçtiği mesafe kriterine göre
        final filtered = allEarthquakes.where((eq) {
          final distance = DistanceCalculationService.calculateDistance(
            lat, lng, eq.latitude, eq.longitude,
          );
          return distance <= maxDistanceKm; // Sadece mesafe kriterine göre
        }).toList();
        
        if (kDebugMode) {
          debugPrint('📊 [Dashboard] Genel sorgudan ${filtered.length} deprem filtrelendi (mesafe: ${maxDistanceKm}km)');
        }
        
        final earthquakeModels = filtered
            .map((entity) => EarthquakeModel.fromEntity(entity))
            .toList();

        final nearbyEarthquakes =
            DistanceCalculationService.sortEarthquakesByDistance(
          earthquakeModels,
          lat,
          lng,
          maxDistanceKm: maxDistanceKm, // Kullanıcının seçtiği mesafe
        );

        if (kDebugMode) {
          debugPrint('✅ [Dashboard] ${nearbyEarthquakes.length} yakındaki deprem filtrelendi (genel sorgu, tüm depremler)');
        }

        // Limit kaldırıldı - tüm uygun depremler döndürülüyor
        return nearbyEarthquakes;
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
        maxDistanceKm: maxDistanceKm, // Kullanıcının seçtiği mesafe
      );

      if (kDebugMode) {
        debugPrint('✅ [Dashboard] ${nearbyEarthquakes.length} yakındaki deprem filtrelendi (mesafe: ${maxDistanceKm}km, tüm depremler)');
      }

      // Limit kaldırıldı - tüm uygun depremler döndürülüyor (sadece mesafe kriterine göre)
      return nearbyEarthquakes;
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

