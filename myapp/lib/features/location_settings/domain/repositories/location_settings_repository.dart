import '../entities/location_settings_entity.dart';

abstract class LocationSettingsRepository {
  Future<LocationSettingsEntity> getLocationSettings();
  Future<void> saveLocationSettings(LocationSettingsEntity settings);
  Future<LocationSettingsEntity> getCurrentLocation();
  Future<List<String>> searchCities(String query);
  Future<LocationSettingsEntity> getCityCoordinates(String cityName);
}