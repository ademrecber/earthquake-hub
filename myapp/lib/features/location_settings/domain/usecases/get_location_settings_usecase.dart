import '../entities/location_settings_entity.dart';
import '../repositories/location_settings_repository.dart';

class GetLocationSettingsUseCase {
  final LocationSettingsRepository repository;

  GetLocationSettingsUseCase(this.repository);

  Future<LocationSettingsEntity> call() async {
    return await repository.getLocationSettings();
  }
}