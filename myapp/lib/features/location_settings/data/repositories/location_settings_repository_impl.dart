import '../../domain/entities/location_settings_entity.dart';
import '../../domain/repositories/location_settings_repository.dart';
import '../datasources/location_local_datasource.dart';
import '../datasources/location_remote_datasource.dart';
import '../models/location_settings_model.dart';

class LocationSettingsRepositoryImpl implements LocationSettingsRepository {
  final LocationLocalDataSource localDataSource;
  final LocationRemoteDataSource remoteDataSource;

  LocationSettingsRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<LocationSettingsEntity> getLocationSettings() async {
    try {
      return await localDataSource.getLocationSettings();
    } catch (e) {
      return LocationSettingsModel.defaultSettings();
    }
  }

  @override
  Future<void> saveLocationSettings(LocationSettingsEntity settings) async {
    final model = LocationSettingsModel(
      city: settings.city,
      latitude: settings.latitude,
      longitude: settings.longitude,
      radiusKm: settings.radiusKm,
      minMagnitude: settings.minMagnitude,
      isGpsEnabled: settings.isGpsEnabled,
      isNotificationEnabled: settings.isNotificationEnabled,
      locationSource: settings.locationSource,
    );
    await localDataSource.saveLocationSettings(model);
  }

  @override
  Future<LocationSettingsEntity> getCurrentLocation() async {
    return await remoteDataSource.getCurrentLocation();
  }

  @override
  Future<List<String>> searchCities(String query) async {
    return await remoteDataSource.searchCities(query);
  }

  @override
  Future<LocationSettingsEntity> getCityCoordinates(String cityName) async {
    return await remoteDataSource.getCityCoordinates(cityName);
  }
}