import '../../domain/entities/user_settings_entity.dart';

class UserSettingsModel extends UserSettingsEntity {
  const UserSettingsModel({
    super.notificationsEnabled,
    super.minMagnitude,
    super.selectedCountry,
    super.soundEnabled,
    super.vibrationEnabled,
    super.theme,
    super.language,
  });

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    return UserSettingsModel(
      notificationsEnabled: json['notificationsEnabled'] ?? true,
      minMagnitude: (json['minMagnitude'] ?? 4.0).toDouble(),
      selectedCountry: json['selectedCountry'] ?? 'all',
      soundEnabled: json['soundEnabled'] ?? true,
      vibrationEnabled: json['vibrationEnabled'] ?? true,
      theme: json['theme'] ?? 'system',
      language: json['language'] ?? 'tr',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationsEnabled': notificationsEnabled,
      'minMagnitude': minMagnitude,
      'selectedCountry': selectedCountry,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'theme': theme,
      'language': language,
    };
  }

  factory UserSettingsModel.fromEntity(UserSettingsEntity entity) {
    return UserSettingsModel(
      notificationsEnabled: entity.notificationsEnabled,
      minMagnitude: entity.minMagnitude,
      selectedCountry: entity.selectedCountry,
      soundEnabled: entity.soundEnabled,
      vibrationEnabled: entity.vibrationEnabled,
      theme: entity.theme,
      language: entity.language,
    );
  }
}