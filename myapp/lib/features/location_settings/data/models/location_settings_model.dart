import '../../domain/entities/location_settings_entity.dart';

class LocationSettingsModel extends LocationSettingsEntity {
  const LocationSettingsModel({
    super.city,
    super.latitude,
    super.longitude,
    required super.radiusKm,
    required super.minMagnitude,
    required super.isGpsEnabled,
    required super.isNotificationEnabled,
    required super.locationSource,
  });

  factory LocationSettingsModel.fromJson(Map<String, dynamic> json) {
    return LocationSettingsModel(
      city: json['city'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      radiusKm: json['radiusKm']?.toDouble() ?? 50.0,
      minMagnitude: json['minMagnitude']?.toDouble() ?? 3.0,
      isGpsEnabled: json['isGpsEnabled'] ?? false,
      isNotificationEnabled: json['isNotificationEnabled'] ?? true,
      locationSource: json['locationSource'] ?? 'none',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'radiusKm': radiusKm,
      'minMagnitude': minMagnitude,
      'isGpsEnabled': isGpsEnabled,
      'isNotificationEnabled': isNotificationEnabled,
      'locationSource': locationSource,
    };
  }

  factory LocationSettingsModel.defaultSettings() {
    return const LocationSettingsModel(
      radiusKm: 50.0,
      minMagnitude: 3.0,
      isGpsEnabled: false,
      isNotificationEnabled: true,
      locationSource: 'none',
    );
  }
}