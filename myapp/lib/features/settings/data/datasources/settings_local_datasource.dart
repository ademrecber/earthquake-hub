import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_settings_model.dart';

abstract class SettingsLocalDataSource {
  Future<UserSettingsModel> getSettings();
  Future<void> saveSettings(UserSettingsModel settings);
  Future<void> clearSettings();
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String settingsKey = 'user_settings';

  SettingsLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<UserSettingsModel> getSettings() async {
    try {
      final settingsString = sharedPreferences.getString(settingsKey);
      if (settingsString != null) {
        final settingsJson = json.decode(settingsString);
        return UserSettingsModel.fromJson(settingsJson);
      }
      return const UserSettingsModel(); // Default settings
    } catch (e) {
      return const UserSettingsModel(); // Default settings on error
    }
  }

  @override
  Future<void> saveSettings(UserSettingsModel settings) async {
    final settingsJson = json.encode(settings.toJson());
    await sharedPreferences.setString(settingsKey, settingsJson);
  }

  @override
  Future<void> clearSettings() async {
    await sharedPreferences.remove(settingsKey);
  }
}