import '../entities/earthquake_entity.dart';
import '../repositories/earthquake_repository.dart';

class GetEarthquakesUseCase {
  final EarthquakeRepository repository;

  GetEarthquakesUseCase(this.repository);

  Future<List<EarthquakeEntity>> call({
    double? minMagnitude,
    double? maxDistance,
    int? limit,
    String? country,
    List<String>? networks,
  }) async {
    return await repository.getEarthquakes(
      minMagnitude: minMagnitude,
      maxDistance: maxDistance,
      limit: limit,
      country: country,
      networks: networks,
    );
  }
}