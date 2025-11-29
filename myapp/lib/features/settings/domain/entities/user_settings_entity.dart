import 'package:equatable/equatable.dart';

class UserSettingsEntity extends Equatable {
  final bool notificationsEnabled;
  final double minMagnitude;
  final String selectedCountry;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final String theme; // 'light', 'dark', 'system'
  final String language; // 'tr', 'en'

  const UserSettingsEntity({
    this.notificationsEnabled = true,
    this.minMagnitude = 4.0,
    this.selectedCountry = 'all',
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.theme = 'system',
    this.language = 'tr',
  });

  UserSettingsEntity copyWith({
    bool? notificationsEnabled,
    double? minMagnitude,
    String? selectedCountry,
    bool? soundEnabled,
    bool? vibrationEnabled,
    String? theme,
    String? language,
  }) {
    return UserSettingsEntity(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      minMagnitude: minMagnitude ?? this.minMagnitude,
      selectedCountry: selectedCountry ?? this.selectedCountry,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      theme: theme ?? this.theme,
      language: language ?? this.language,
    );
  }

  @override
  List<Object?> get props => [
        notificationsEnabled,
        minMagnitude,
        selectedCountry,
        soundEnabled,
        vibrationEnabled,
        theme,
        language,
      ];
}