import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../domain/entities/emergency_guide_entity.dart' hide SafeAreaEntity;
import '../../../safe_areas/domain/repositories/safe_area_repository.dart';
import '../../../safe_areas/domain/entities/safe_area_entity.dart';
import '../../../../core/services/service_locator.dart';

class EmergencyGuideService {
  static List<EmergencyGuideEntity> getEmergencyGuides() {
    return [
      const EmergencyGuideEntity(
        id: 'during_earthquake',
        title: 'Deprem Sırasında',
        description: 'Deprem anında yapılması gerekenler',
        icon: '🚨',
        category: 'during',
        priority: 1,
        steps: [
          'Sakin kalın, panik yapmayın',
          'İçerideyseniz: Çök, Kapan, Tutun',
          'Masa altına saklanın',
          'Dışarıdayseniz: Açık alana çıkın',
          'Binalardan, camlardan uzak durun',
          'Asansör kullanmayın',
          'Merdivenlerde koşmayın',
        ],
      ),
      const EmergencyGuideEntity(
        id: 'after_earthquake',
        title: 'Deprem Sonrası',
        description: 'Deprem bittikten sonra yapılacaklar',
        icon: '✅',
        category: 'after',
        priority: 2,
        steps: [
          'Yaralanmaları kontrol edin',
          'Gaz kaçağı kontrolü yapın',
          'Elektrik tesisatını kontrol edin',
          'Artçı sarsıntılara hazır olun',
          'Radyo dinleyin',
          'Acil çantanızı alın',
          'Güvenli alana gidin',
        ],
      ),
      const EmergencyGuideEntity(
        id: 'before_earthquake',
        title: 'Deprem Öncesi Hazırlık',
        description: 'Depreme hazırlık için yapılacaklar',
        icon: '📋',
        category: 'before',
        priority: 3,
        steps: [
          'Acil durum çantası hazırlayın',
          'Aile buluşma noktası belirleyin',
          'Acil telefon numaralarını kaydedin',
          'Evdeki tehlikeli eşyaları sabitleyin',
          'Yangın söndürücü bulundurun',
          'İlk yardım eğitimi alın',
          'Deprem sigortası yaptırın',
        ],
      ),
      const EmergencyGuideEntity(
        id: 'emergency_bag',
        title: 'Acil Durum Çantası',
        description: 'Çantada bulunması gerekenler',
        icon: '🎒',
        category: 'preparation',
        priority: 4,
        steps: [
          'Su (kişi başı 3 litre/gün)',
          'Konserve yiyecekler',
          'İlk yardım malzemeleri',
          'El feneri ve piller',
          'Radyo',
          'Önemli belgeler (fotokopi)',
          'Nakit para',
          'İlaçlar',
          'Battaniye',
          'Kişisel hijyen malzemeleri',
        ],
      ),
    ];
  }

  /// Get nearby safe areas using real repository (Google Places API + OpenStreetMap)
  /// 
  /// Returns empty list if repository is not available or on error
  static Future<List<SafeAreaEntity>> getSafeAreas(
    double userLat,
    double userLon, {
    double radiusKm = 5.0,
  }) async {
    try {
      // Check if SafeAreaRepository is registered
      if (!sl.isRegistered<SafeAreaRepository>()) {
        if (kDebugMode) {
          debugPrint('⚠️ [EmergencyGuide] SafeAreaRepository not registered, returning empty list');
        }
        return _getFallbackSafeAreas(userLat, userLon);
      }

      // Get repository from service locator
      final repository = sl<SafeAreaRepository>();

      // Fetch real safe areas from Google Places API + OpenStreetMap
      final safeAreas = await repository.getNearbySafeAreas(
        latitude: userLat,
        longitude: userLon,
        radiusKm: radiusKm,
      );

      if (kDebugMode) {
        debugPrint('✅ [EmergencyGuide] ${safeAreas.length} güvenli alan bulundu (Google Places + OpenStreetMap)');
      }

      // Return real data (already sorted by distance)
      return safeAreas;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [EmergencyGuide] getSafeAreas hatası: $e');
      }
      // On error, return fallback data
      return _getFallbackSafeAreas(userLat, userLon);
    }
  }

  /// Fallback: İstanbul örnek güvenli alanları (repository yoksa veya hata durumunda)
  static List<SafeAreaEntity> _getFallbackSafeAreas(double userLat, double userLon) {
    if (kDebugMode) {
      debugPrint('📋 [EmergencyGuide] Fallback safe areas kullanılıyor (İstanbul örnekleri)');
    }

    final areas = [
      SafeAreaEntity(
        id: 'taksim_gezi',
        name: 'Taksim Gezi Parkı',
        type: 'park',
        address: 'Taksim, Beyoğlu/İstanbul',
        latitude: 41.0370,
        longitude: 28.9857,
        distanceKm: _calculateDistance(userLat, userLon, 41.0370, 28.9857),
        capacity: 5000,
        isOpen24h: true,
        source: 'fallback',
      ),
      SafeAreaEntity(
        id: 'sultanahmet_square',
        name: 'Sultanahmet Meydanı',
        type: 'square',
        address: 'Sultanahmet, Fatih/İstanbul',
        latitude: 41.0058,
        longitude: 28.9784,
        distanceKm: _calculateDistance(userLat, userLon, 41.0058, 28.9784),
        capacity: 3000,
        isOpen24h: true,
        source: 'fallback',
      ),
      SafeAreaEntity(
        id: 'gulhane_park',
        name: 'Gülhane Parkı',
        type: 'park',
        address: 'Eminönü, Fatih/İstanbul',
        latitude: 41.0115,
        longitude: 28.9815,
        distanceKm: _calculateDistance(userLat, userLon, 41.0115, 28.9815),
        capacity: 2000,
        isOpen24h: true,
        source: 'fallback',
      ),
      SafeAreaEntity(
        id: 'besiktas_park',
        name: 'Beşiktaş Sahil Parkı',
        type: 'park',
        address: 'Beşiktaş/İstanbul',
        latitude: 41.0422,
        longitude: 29.0067,
        distanceKm: _calculateDistance(userLat, userLon, 41.0422, 29.0067),
        capacity: 1500,
        isOpen24h: true,
        source: 'fallback',
      ),
      SafeAreaEntity(
        id: 'kadikoy_square',
        name: 'Kadıköy Meydanı',
        type: 'square',
        address: 'Kadıköy/İstanbul',
        latitude: 40.9908,
        longitude: 29.0248,
        distanceKm: _calculateDistance(userLat, userLon, 40.9908, 29.0248),
        capacity: 2500,
        isOpen24h: true,
        source: 'fallback',
      ),
    ];

    // Mesafeye göre sırala
    areas.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return areas;
  }

  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  static double _toRadians(double degree) {
    return degree * (pi / 180);
  }
}