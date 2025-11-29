import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/location_settings_model.dart';

abstract class LocationLocalDataSource {
  Future<LocationSettingsModel> getLocationSettings();
  Future<void> saveLocationSettings(LocationSettingsModel settings);
}

class LocationLocalDataSourceImpl implements LocationLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String locationSettingsKey = 'location_settings';

  LocationLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<LocationSettingsModel> getLocationSettings() async {
    final jsonString = sharedPreferences.getString(locationSettingsKey);
    if (jsonString != null) {
      final jsonMap = json.decode(jsonString);
      return LocationSettingsModel.fromJson(jsonMap);
    }
    return LocationSettingsModel.defaultSettings();
  }

  @override
  Future<void> saveLocationSettings(LocationSettingsModel settings) async {
    final jsonString = json.encode(settings.toJson());
    await sharedPreferences.setString(locationSettingsKey, jsonString);
  }
}