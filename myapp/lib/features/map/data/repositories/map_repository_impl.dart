import 'dart:math';
// DISABLED: Firestore - Supabase'e geçiş yaptık, maliyet azaltma
// import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/map_marker_entity.dart';
import '../../domain/repositories/map_repository.dart';
import '../../../earthquake/data/models/earthquake_model.dart';
import '../../../earthquake/domain/repositories/earthquake_repository.dart';
import '../models/map_marker_model.dart';

class MapRepositoryImpl implements MapRepository {
  final EarthquakeRepository _earthquakeRepository;

  MapRepositoryImpl({required EarthquakeRepository earthquakeRepository})
      : _earthquakeRepository = earthquakeRepository;

  @override
  Future<List<MapMarkerEntity>> getEarthquakeMarkers({
    String? country,
    double? minMagnitude,
    double? userLatitude,
    double? userLongitude,
    double? radiusKm,
  }) async {
    try {
      // DISABLED: Firestore kaldırıldı - Supabase'e geçiş yaptık
      // Artık EarthquakeRepository'den veri çekiyoruz (API'den)
      
      // Eğer kullanıcı konumu verilmişse, konum bazlı sorgu yap
      List<EarthquakeModel> earthquakes;
      if (userLatitude != null && userLongitude != null && radiusKm != null) {
        final entities = await _earthquakeRepository.getEarthquakesByLocation(
          latitude: userLatitude,
          longitude: userLongitude,
          radiusKm: radiusKm,
          minMagnitude: minMagnitude,
        );
        earthquakes = entities.map((e) => EarthquakeModel.fromEntity(e)).toList();
      } else {
        // Genel sorgu
        final entities = await _earthquakeRepository.getEarthquakes(
          minMagnitude: minMagnitude,
          limit: 100,
          country: country,
        );
        earthquakes = entities.map((e) => EarthquakeModel.fromEntity(e)).toList();
      }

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