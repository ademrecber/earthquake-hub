import '../entities/map_marker_entity.dart';
import '../repositories/map_repository.dart';

class GetEarthquakeMarkersUseCase {
  final MapRepository repository;

  GetEarthquakeMarkersUseCase(this.repository);

  Future<List<MapMarkerEntity>> call({
    String? country,
    double? minMagnitude,
    double? userLatitude,
    double? userLongitude,
    double? radiusKm,
  }) async {
    return await repository.getEarthquakeMarkers(
      country: country,
      minMagnitude: minMagnitude,
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      radiusKm: radiusKm,
    );
  }
}