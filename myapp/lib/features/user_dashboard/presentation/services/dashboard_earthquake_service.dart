import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../earthquake/data/models/earthquake_model.dart';
import '../../../enhanced_distance/data/services/distance_calculation_service.dart';
import '../../../enhanced_distance/domain/entities/nearby_earthquake_entity.dart';

/// Dashboard deprem veri servisi
class DashboardEarthquakeService {
  /// Yakındaki depremleri yükle
  Future<List<NearbyEarthquakeEntity>> loadNearbyEarthquakes(
    double lat,
    double lng,
  ) async {
    try {
      // Firestore'dan oku (tek kaynak, cache'li)
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore
          .collection('earthquakes')
          .orderBy('occurredAt', descending: true)
          .limit(50)
          .get();

      final earthquakes = snapshot.docs.map((doc) {
        final data = doc.data();
        return EarthquakeModel(
          id: data['eventId']?.toString() ?? doc.id,
          magnitude: (data['magnitude'] as num?)?.toDouble() ?? 0.0,
          location: data['location']?.toString() ?? 'Bilinmeyen',
          dateTime: (data['occurredAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
          longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
          depth: (data['depth'] as num?)?.toDouble() ?? 0.0,
          source: data['source']?.toString() ?? 'AFAD',
        );
      })
          .where((eq) => eq.magnitude >= 2.0) // Client-side magnitude filtresi
          .toList();

      final nearbyEarthquakes =
          DistanceCalculationService.sortEarthquakesByDistance(
        earthquakes,
        lat,
        lng,
        maxDistanceKm: 200,
      );

      // Limit to 5 nearest earthquakes
      return nearbyEarthquakes.take(5).toList();
    } catch (e) {
      return [];
    }
  }
}

