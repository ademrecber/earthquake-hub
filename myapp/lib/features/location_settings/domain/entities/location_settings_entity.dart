class LocationSettingsEntity {
  final String? city;
  final double? latitude;
  final double? longitude;
  final double radiusKm;
  final double minMagnitude;
  final bool isGpsEnabled;
  final bool isNotificationEnabled;
  final String locationSource; // 'gps', 'manual', 'none'

  const LocationSettingsEntity({
    this.city,
    this.latitude,
    this.longitude,
    required this.radiusKm,
    required this.minMagnitude,
    required this.isGpsEnabled,
    required this.isNotificationEnabled,
    required this.locationSource,
  });

  bool get hasLocation => latitude != null && longitude != null;
  
  LocationSettingsEntity copyWith({
    String? city,
    double? latitude,
    double? longitude,
    double? radiusKm,
    double? minMagnitude,
    bool? isGpsEnabled,
    bool? isNotificationEnabled,
    String? locationSource,
  }) {
    return LocationSettingsEntity(
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusKm: radiusKm ?? this.radiusKm,
      minMagnitude: minMagnitude ?? this.minMagnitude,
      isGpsEnabled: isGpsEnabled ?? this.isGpsEnabled,
      isNotificationEnabled: isNotificationEnabled ?? this.isNotificationEnabled,
      locationSource: locationSource ?? this.locationSource,
    );
  }
}