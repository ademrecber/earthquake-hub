import '../entities/user_settings_entity.dart';
import '../repositories/settings_repository.dart';

class SaveSettingsUseCase {
  final SettingsRepository repository;

  SaveSettingsUseCase(this.repository);

  Future<void> call(UserSettingsEntity settings) async {
    return await repository.saveSettings(settings);
  }
}