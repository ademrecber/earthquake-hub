import '../../domain/entities/earthquake_entity.dart';
import '../../domain/repositories/earthquake_repository.dart';
import '../datasources/earthquake_remote_datasource.dart';
import '../datasources/earthquake_firestore_datasource.dart';

/// MODÜLER DEPREM REPOSITORY
/// 
/// Strateji:
/// 1. PRIMARY: Firestore'dan oku (Firebase Functions yazıyor - tek kaynak)
/// 2. FALLBACK: API'den çek (Firestore boşsa veya hata varsa)
/// 
/// Bu sayede hem liste hem bildirimler aynı kaynaktan geliyor!
class EarthquakeRepositoryImpl implements EarthquakeRepository {
  final EarthquakeFirestoreDataSource firestoreDataSource;
  final EarthquakeRemoteDataSource remoteDataSource;

  EarthquakeRepositoryImpl({
    required this.firestoreDataSource,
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
      
      // Network seçimlerini kontrol et
      final useAfad = networks == null || networks.contains('AFAD');
      final isTurkey = country == 'turkey' || country == null;

      // 1. AFAD için: Firestore (PRIMARY) → API (FALLBACK)
      if (useAfad && isTurkey) {
        try {
          final firestoreEarthquakes = await firestoreDataSource.getEarthquakes(
            minMagnitude: minMagnitude,
            limit: limit,
            country: country,
            networks: ['AFAD'], // Sadece AFAD için Firestore
          );
          
          if (firestoreEarthquakes.isNotEmpty) {
            allEarthquakes.addAll(firestoreEarthquakes);
          }
        } catch (e) {
          // Firestore hatası - API'ye geç
        }
      }

      // 2. Tüm API'lerden çek (USGS, AFAD API fallback, diğer ülkeler)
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
        
        // Firestore'dan gelenleri API'den gelenlerle birleştir
        // Duplicate kontrolü: aynı ID'ye sahip depremleri tekilleştir
        final existingIds = allEarthquakes.map((e) => e.id).toSet();
        final newFromApi = apiEarthquakes.where((e) => !existingIds.contains(e.id)).toList();
        allEarthquakes.addAll(newFromApi);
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
      final earthquakes = await getEarthquakes(minMagnitude: minMagnitude);
      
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