import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/earthquake_details_entity.dart';

class EarthquakeDetailsService {
  
  static EarthquakeDetailsEntity generateDetails(EarthquakeEntity earthquake) {
    return EarthquakeDetailsEntity(
      earthquakeId: earthquake.id,
      depth: earthquake.depth,
      depthCategory: _getDepthCategory(earthquake.depth),
      faultLine: _getFaultLine(earthquake.latitude, earthquake.longitude),
      region: _getRegion(earthquake.location),
      aftershocks: _generateAftershocks(earthquake),
      history: _generateHistory(earthquake),
      intensity: _getIntensity(earthquake.magnitude),
      tsunamiRisk: _getTsunamiRisk(earthquake.magnitude, earthquake.depth),
    );
  }

  static String _getDepthCategory(double depth) {
    if (depth <= 10) return 'Yüzeysel (0-10 km)';
    if (depth <= 70) return 'Sığ (10-70 km)';
    if (depth <= 300) return 'Orta (70-300 km)';
    return 'Derin (300+ km)';
  }

  static String? _getFaultLine(double lat, double lng) {
    // Türkiye fay hatları (basit implementasyon)
    if (lat > 40.0 && lat < 41.5 && lng > 26.0 && lng < 32.0) {
      return 'Kuzey Anadolu Fay Hattı';
    }
    if (lat > 36.0 && lat < 38.0 && lng > 28.0 && lng < 32.0) {
      return 'Doğu Anadolu Fay Hattı';
    }
    if (lat > 37.0 && lat < 39.0 && lng > 26.0 && lng < 30.0) {
      return 'Batı Anadolu Fay Sistemi';
    }
    return null;
  }

  static String _getRegion(String location) {
    if (location.contains('İstanbul')) return 'Marmara Bölgesi';
    if (location.contains('Ankara')) return 'İç Anadolu Bölgesi';
    if (location.contains('İzmir')) return 'Ege Bölgesi';
    if (location.contains('Antalya')) return 'Akdeniz Bölgesi';
    if (location.contains('Trabzon')) return 'Karadeniz Bölgesi';
    if (location.contains('Erzurum')) return 'Doğu Anadolu Bölgesi';
    if (location.contains('Diyarbakır')) return 'Güneydoğu Anadolu Bölgesi';
    return 'Bilinmeyen Bölge';
  }

  static List<AftershockEntity> _generateAftershocks(EarthquakeEntity earthquake) {
    if (earthquake.magnitude < 4.0) return [];
    
    final List<AftershockEntity> aftershocks = [];
    final baseCount = (earthquake.magnitude - 3.0) * 2;
    
    for (int i = 0; i < baseCount.toInt(); i++) {
      aftershocks.add(AftershockEntity(
        id: '${earthquake.id}_aftershock_$i',
        magnitude: earthquake.magnitude - (0.5 + (i * 0.2)),
        dateTime: earthquake.dateTime.add(Duration(hours: i + 1)),
        probability: (80 - (i * 10)).clamp(10, 80).toDouble(),
      ));
    }
    
    return aftershocks;
  }

  static EarthquakeHistoryEntity _generateHistory(EarthquakeEntity earthquake) {
    // Basit geçmiş analizi (gerçek uygulamada veritabanından gelir)
    final nearbyEarthquakes = <HistoricalEarthquakeEntity>[
      HistoricalEarthquakeEntity(
        magnitude: 4.2,
        dateTime: DateTime.now().subtract(const Duration(days: 30)),
        distance: 15.5,
      ),
      HistoricalEarthquakeEntity(
        magnitude: 3.8,
        dateTime: DateTime.now().subtract(const Duration(days: 60)),
        distance: 22.1,
      ),
      HistoricalEarthquakeEntity(
        magnitude: 5.1,
        dateTime: DateTime.now().subtract(const Duration(days: 180)),
        distance: 8.3,
      ),
    ];

    return EarthquakeHistoryEntity(
      nearbyEarthquakes: nearbyEarthquakes,
      totalCount: nearbyEarthquakes.length + 15, // Toplam sayı
      averageMagnitude: 4.1,
      lastMajorEarthquake: DateTime.now().subtract(const Duration(days: 180)),
    );
  }

  static String _getIntensity(double magnitude) {
    if (magnitude >= 7.0) return 'IX - Yıkıcı';
    if (magnitude >= 6.0) return 'VIII - Şiddetli Hasar';
    if (magnitude >= 5.0) return 'VII - Çok Güçlü';
    if (magnitude >= 4.0) return 'VI - Güçlü';
    if (magnitude >= 3.0) return 'V - Orta';
    return 'IV - Hafif';
  }

  static String? _getTsunamiRisk(double magnitude, double depth) {
    if (magnitude >= 6.5 && depth <= 50) {
      return 'Yüksek Tsunami Riski';
    }
    if (magnitude >= 5.5 && depth <= 30) {
      return 'Orta Tsunami Riski';
    }
    return null;
  }
}