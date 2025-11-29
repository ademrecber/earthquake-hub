import '../../domain/entities/user_settings_entity.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_datasource.dart';
import '../models/user_settings_model.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDataSource localDataSource;

  SettingsRepositoryImpl({required this.localDataSource});

  @override
  Future<UserSettingsEntity> getSettings() async {
    try {
      return await localDataSource.getSettings();
    } catch (e) {
      throw Exception('Ayarlar yüklenemedi: $e');
    }
  }

  @override
  Future<void> saveSettings(UserSettingsEntity settings) async {
    try {
      final settingsModel = UserSettingsModel.fromEntity(settings);
      await localDataSource.saveSettings(settingsModel);
    } catch (e) {
      throw Exception('Ayarlar kaydedilemedi: $e');
    }
  }

  @override
  Future<void> resetSettings() async {
    try {
      await localDataSource.clearSettings();
    } catch (e) {
      throw Exception('Ayarlar sıfırlanamadı: $e');
    }
  }
}