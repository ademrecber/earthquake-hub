import '../../domain/entities/earthquake_entity.dart';
import '../../domain/repositories/earthquake_repository.dart';
import '../datasources/earthquake_remote_datasource.dart';
// DISABLED: Firestore datasource - Supabase'e geçiş yaptık, maliyet azaltma
// import '../datasources/earthquake_firestore_datasource.dart';

/// MODÜLER DEPREM REPOSITORY
/// 
/// Strateji:
/// 1. PRIMARY: API'den çek (AFAD, USGS, EMSC)
/// 2. Supabase: Deprem verileri Supabase'de saklanıyor (bildirimler için)
/// 
/// Firestore kaldırıldı - maliyet azaltma için Supabase kullanıyoruz!
class EarthquakeRepositoryImpl implements EarthquakeRepository {
  // DISABLED: Firestore datasource - Supabase'e geçiş yaptık
  // final EarthquakeFirestoreDataSource firestoreDataSource;
  final EarthquakeRemoteDataSource remoteDataSource;

  EarthquakeRepositoryImpl({
    // required this.firestoreDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<List<EarthquakeEntity>> getEarthquakes({
    double? minMagnitude,
    double? maxDistance,
    int? limit,
    String? country,
    List<String>? networks,
  }) async {
    try {
      final List<EarthquakeEntity> allEarthquakes = [];
      
      // DISABLED: Firestore kaldırıldı - Supabase'e geçiş yaptık
      // Artık sadece API'den çekiyoruz (AFAD, USGS, EMSC)
      
      // Tüm API'lerden çek (USGS, AFAD API, EMSC, diğer ülkeler)
      // RemoteDataSource zaten akıllı seçim yapıyor:
      // - Türkiye + AFAD seçiliyse → AFAD API (Firestore boşsa)
      // - Türkiye + USGS seçiliyse → USGS API
      // - Global → USGS API
      // - Diğer ülkeler → USGS API
      try {
        final apiEarthquakes = await remoteDataSource.getEarthquakes(
          minMagnitude: minMagnitude,
          limit: limit,
          country: country,
          networks: networks,
        );
        
        // API'den gelen depremleri ekle
        allEarthquakes.addAll(apiEarthquakes);
      } catch (e) {
        // API hatası - sadece Firestore'dan gelenlerle devam et
      }

      // Tarihe göre sırala (en yeni önce)
      allEarthquakes.sort((a, b) => b.dateTime.compareTo(a.dateTime));

      // Limit uygula
      return allEarthquakes.take(limit ?? 100).toList();
    } catch (e) {
      throw Exception('Deprem verileri alınamadı: $e');
    }
  }

  @override
  Future<List<EarthquakeEntity>> getEarthquakesByLocation({
    required double latitude,
    required double longitude,
    required double radiusKm,
    double? minMagnitude,
  }) async {
    try {
      // EMSC kullan (Türkiye için daha hızlı ve güncel)
      // Türkiye koordinatları içinde mi kontrol et
      final isTurkey = latitude >= 36.0 && latitude <= 42.0 && 
                       longitude >= 26.0 && longitude <= 45.0;
      
      final networks = isTurkey ? ['EMSC'] : null; // Türkiye için EMSC, diğerleri için varsayılan
      
      final earthquakes = await getEarthquakes(
        minMagnitude: minMagnitude,
        networks: networks,
      );
      
      // Mesafe hesaplama (basit)
      return earthquakes.where((earthquake) {
        final distance = _calculateDistance(
          latitude, longitude,
          earthquake.latitude, earthquake.longitude,
        );
        return distance <= radiusKm;
      }).toList();
    } catch (e) {
      throw Exception('Konum bazlı deprem verileri alınamadı: $e');
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    // Basit mesafe hesaplama (Haversine formülü)
    const double earthRadius = 6371; // km
    final double dLat = (lat2 - lat1) * (3.14159 / 180);
    final double dLon = (lon2 - lon1) * (3.14159 / 180);
    
    final double a = (dLat / 2) * (dLat / 2) +
        (lat1 * (3.14159 / 180)) * (lat2 * (3.14159 / 180)) *
        (dLon / 2) * (dLon / 2);
    
    final double c = 2 * (a < 1 ? (a).abs() : 1);
    return earthRadius * c;
  }
}