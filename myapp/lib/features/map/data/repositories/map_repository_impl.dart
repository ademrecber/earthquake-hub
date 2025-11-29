import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/map_marker_entity.dart';
import '../../domain/repositories/map_repository.dart';
import '../../../earthquake/data/models/earthquake_model.dart';
import '../models/map_marker_model.dart';

class MapRepositoryImpl implements MapRepository {
  final FirebaseFirestore _firestore;

  MapRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<MapMarkerEntity>> getEarthquakeMarkers({
    String? country,
    double? minMagnitude,
    double? userLatitude,
    double? userLongitude,
    double? radiusKm,
  }) async {
    try {
      // OPTIMIZE: Firestore'dan oku (tek kaynak, cache'li)
      // API çağrısı yapma - Firestore zaten güncel (Cloud Functions yazıyor)
      // NOT: Index gerektirmemek için sadece orderBy kullan, magnitude filtresini client-side yap
      Query query = _firestore
          .collection('earthquakes')
          .orderBy('occurredAt', descending: true)
          .limit(100);

      final snapshot = await query.get();

      final earthquakes = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) {
          return EarthquakeModel(
            id: doc.id,
            magnitude: 0.0,
            location: 'Bilinmeyen',
            dateTime: DateTime.now(),
            latitude: 0.0,
            longitude: 0.0,
            depth: 0.0,
            source: 'AFAD',
          );
        }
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
      .where((eq) => eq.magnitude > 0)
      .where((eq) => minMagnitude == null || eq.magnitude >= minMagnitude) // Client-side magnitude filtresi
      .toList();

      List<MapMarkerModel> markers = earthquakes
          .map((earthquake) => MapMarkerModel.fromEarthquakeModel(earthquake))
          .toList();

      // Location-based filtering if user location provided
      if (userLatitude != null && userLongitude != null && radiusKm != null) {
        markers = markers.where((marker) {
          final distance = _calculateDistance(
            userLatitude,
            userLongitude,
            marker.latitude,
            marker.longitude,
          );
          return distance <= radiusKm;
        }).toList();
      }

      return markers;
    } catch (e) {
      throw Exception('Failed to load earthquake markers: $e');
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    final double a = 
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) * 
        sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * (pi / 180);
  }
}