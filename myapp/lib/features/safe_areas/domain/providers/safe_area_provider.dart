import '../entities/safe_area_entity.dart';

/// Safe Area Provider Interface
/// 
/// Modüler yapı: Farklı data source'ları (Google Places, OpenStreetMap, vs.)
/// bu interface'i implement eder. Repository hangi provider'ları kullanacağını
/// config'den alır.
/// 
/// İleride Google Maps'i kaldırıp OpenStreetMap'e geçmek isterseniz,
/// sadece config'i değiştirmeniz yeterli - kod değişikliği yok!
abstract class SafeAreaProvider {
  /// Provider'ın adı (debug için)
  String get name;
  
  /// Provider aktif mi? (config'den kontrol edilir)
  bool get isEnabled;
  
  /// Yakındaki güvenli alanları getir
  Future<List<SafeAreaEntity>> getNearbySafeAreas({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  });
}

