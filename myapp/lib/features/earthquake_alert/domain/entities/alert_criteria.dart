class AlertTimeSettings {
  final bool silentModeEnabled;
  final int silentStartHour;
  final int silentEndHour;
  final bool weekendEnabled;

  const AlertTimeSettings({
    required this.silentModeEnabled,
    required this.silentStartHour,
    required this.silentEndHour,
    required this.weekendEnabled,
  });

  Map<String, dynamic> toJson() {
    return {
      'silentModeEnabled': silentModeEnabled,
      'silentStartHour': silentStartHour,
      'silentEndHour': silentEndHour,
      'weekendEnabled': weekendEnabled,
    };
  }

  factory AlertTimeSettings.fromJson(Map<String, dynamic> json) {
    return AlertTimeSettings(
      silentModeEnabled: json['silentModeEnabled'] ?? false,
      silentStartHour: json['silentStartHour'] ?? 22,
      silentEndHour: json['silentEndHour'] ?? 7,
      weekendEnabled: json['weekendEnabled'] ?? true,
    );
  }
}

class AlertCriteria {
  final double minMagnitude;
  final double maxDistanceKm;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool pushNotificationEnabled;
  final String selectedSound;
  final List<String> monitoredLocationIds;
  final bool isActive;
  final AlertTimeSettings? timeSettings;

  const AlertCriteria({
    required this.minMagnitude,
    required this.maxDistanceKm,
    required this.soundEnabled,
    required this.vibrationEnabled,
    required this.pushNotificationEnabled,
    required this.selectedSound,
    required this.monitoredLocationIds,
    required this.isActive,
    this.timeSettings,
  });

  AlertCriteria copyWith({
    double? minMagnitude,
    double? maxDistanceKm,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? pushNotificationEnabled,
    String? selectedSound,
    List<String>? monitoredLocationIds,
    bool? isActive,
    AlertTimeSettings? timeSettings,
  }) {
    return AlertCriteria(
      minMagnitude: minMagnitude ?? this.minMagnitude,
      maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      pushNotificationEnabled: pushNotificationEnabled ?? this.pushNotificationEnabled,
      selectedSound: selectedSound ?? this.selectedSound,
      monitoredLocationIds: monitoredLocationIds ?? this.monitoredLocationIds,
      isActive: isActive ?? this.isActive,
      timeSettings: timeSettings ?? this.timeSettings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'minMagnitude': minMagnitude,
      'maxDistanceKm': maxDistanceKm,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'pushNotificationEnabled': pushNotificationEnabled,
      'selectedSound': selectedSound,
      'monitoredLocationIds': monitoredLocationIds,
      'isActive': isActive,
      'timeSettings': timeSettings?.toJson(),
    };
  }

  factory AlertCriteria.fromJson(Map<String, dynamic> json) {
    return AlertCriteria(
      minMagnitude: json['minMagnitude']?.toDouble() ?? 4.0,
      maxDistanceKm: json['maxDistanceKm']?.toDouble() ?? 50.0,
      soundEnabled: json['soundEnabled'] ?? true,
      vibrationEnabled: json['vibrationEnabled'] ?? true,
      pushNotificationEnabled: json['pushNotificationEnabled'] ?? true,
      selectedSound: json['selectedSound'] ?? 'emergency_alert',
      monitoredLocationIds: List<String>.from(json['monitoredLocationIds'] ?? []),
      isActive: json['isActive'] ?? true,
      timeSettings: json['timeSettings'] != null 
        ? AlertTimeSettings.fromJson(json['timeSettings']) 
        : null,
    );
  }

  static AlertCriteria get defaultCriteria => const AlertCriteria(
    minMagnitude: 4.0,
    maxDistanceKm: 50.0,
    soundEnabled: true,
    vibrationEnabled: true,
    pushNotificationEnabled: true,
    selectedSound: 'emergency_alert',
    monitoredLocationIds: [],
    isActive: true,
    timeSettings: null,
  );
}