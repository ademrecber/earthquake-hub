import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/earthquake_model.dart';

/// Firestore'dan deprem verilerini okur (PRIMARY SOURCE)
/// Firebase Functions AFAD API'den çekip Firestore'a yazıyor
/// Bu sayede hem liste hem bildirimler aynı kaynaktan geliyor
class EarthquakeFirestoreDataSource {
  final FirebaseFirestore _firestore;

  EarthquakeFirestoreDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Firestore'dan depremleri çeker
  /// 
  /// [minMagnitude] - Minimum büyüklük filtresi (Firestore query'de kullanılır)
  /// [limit] - Maksimum sonuç sayısı
  /// [country] - Ülke filtresi (şimdilik sadece 'turkey' destekleniyor)
  /// [networks] - Network filtresi (şimdilik sadece 'AFAD' destekleniyor)
  Future<List<EarthquakeModel>> getEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
    List<String>? networks,
  }) async {
    try {
      // Sadece Türkiye ve AFAD için Firestore kullan
      if (country != 'turkey' && country != null) {
        return []; // Diğer ülkeler için Firestore'da veri yok
      }

      if (networks != null && !networks.contains('AFAD')) {
        return []; // Sadece AFAD için Firestore'da veri var
      }

      Query query = _firestore
          .collection('earthquakes')
          .orderBy('occurredAt', descending: true);

      // Magnitude filtresi (Firestore'da index gerekebilir)
      if (minMagnitude != null && minMagnitude > 0) {
        query = query.where('magnitude', isGreaterThanOrEqualTo: minMagnitude);
      }

      // Limit
      if (limit != null && limit > 0) {
        query = query.limit(limit);
      } else {
        query = query.limit(100); // Default limit
      }

      final snapshot = await query.get();

      final earthquakes = snapshot.docs
          .map((doc) => _mapToModel(doc.data() as Map<String, dynamic>, doc.id))
          .where((eq) => eq.magnitude > 0)
          .toList();

      return earthquakes;
    } catch (e) {
      // Firestore hatası - boş liste döndür (fallback devreye girer)
      return [];
    }
  }

  /// Firestore document'ını EarthquakeModel'e çevirir
  EarthquakeModel _mapToModel(Map<String, dynamic> data, String docId) {
    try {
      return EarthquakeModel(
        id: data['eventId']?.toString() ?? docId,
        magnitude: (data['magnitude'] as num?)?.toDouble() ?? 0.0,
        location: data['location']?.toString() ?? 'Bilinmeyen Konum',
        dateTime: _parseTimestamp(data['occurredAt']),
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
        depth: (data['depth'] as num?)?.toDouble() ?? 0.0,
        source: data['source']?.toString() ?? 'AFAD',
      );
    } catch (e) {
      // Parse hatası - default değerlerle döndür
      return EarthquakeModel(
        id: docId,
        magnitude: 0.0,
        location: 'Bilinmeyen',
        dateTime: DateTime.now(),
        latitude: 0.0,
        longitude: 0.0,
        depth: 0.0,
        source: 'AFAD',
      );
    }
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}

