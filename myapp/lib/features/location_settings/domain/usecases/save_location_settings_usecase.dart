import '../entities/location_settings_entity.dart';
import '../repositories/location_settings_repository.dart';

class SaveLocationSettingsUseCase {
  final LocationSettingsRepository repository;

  SaveLocationSettingsUseCase(this.repository);

  Future<void> call(LocationSettingsEntity settings) async {
    await repository.saveLocationSettings(settings);
  }
}