import '../entities/user_settings_entity.dart';
import '../repositories/settings_repository.dart';

class GetSettingsUseCase {
  final SettingsRepository repository;

  GetSettingsUseCase(this.repository);

  Future<UserSettingsEntity> call() async {
    return await repository.getSettings();
  }
}