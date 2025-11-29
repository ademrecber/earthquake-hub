import '../entities/location_settings_entity.dart';
import '../repositories/location_settings_repository.dart';

class GetCurrentLocationUseCase {
  final LocationSettingsRepository repository;

  GetCurrentLocationUseCase(this.repository);

  Future<LocationSettingsEntity> call() async {
    return await repository.getCurrentLocation();
  }
}