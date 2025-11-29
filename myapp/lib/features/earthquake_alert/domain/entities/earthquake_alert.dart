import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../enums/alert_severity.dart';

class EarthquakeAlert {
  final String id;
  final EarthquakeEntity earthquake;
  final double distanceFromUserKm;
  final String nearestLocationName;
  final DateTime alertTime;
  final AlertSeverity severity;
  final bool wasNotificationSent;
  final bool wasSoundPlayed;
  final bool wasVibrationTriggered;
  final DateTime timestamp;
  final String message;
  final bool isRead;

  const EarthquakeAlert({
    required this.id,
    required this.earthquake,
    required this.distanceFromUserKm,
    required this.nearestLocationName,
    required this.alertTime,
    required this.severity,
    required this.wasNotificationSent,
    required this.wasSoundPlayed,
    required this.wasVibrationTriggered,
    required this.timestamp,
    required this.message,
    this.isRead = false,
  });

  EarthquakeAlert copyWith({
    String? id,
    EarthquakeEntity? earthquake,
    double? distanceFromUserKm,
    String? nearestLocationName,
    DateTime? alertTime,
    AlertSeverity? severity,
    bool? wasNotificationSent,
    bool? wasSoundPlayed,
    bool? wasVibrationTriggered,
    DateTime? timestamp,
    String? message,
    bool? isRead,
  }) {
    return EarthquakeAlert(
      id: id ?? this.id,
      earthquake: earthquake ?? this.earthquake,
      distanceFromUserKm: distanceFromUserKm ?? this.distanceFromUserKm,
      nearestLocationName: nearestLocationName ?? this.nearestLocationName,
      alertTime: alertTime ?? this.alertTime,
      severity: severity ?? this.severity,
      wasNotificationSent: wasNotificationSent ?? this.wasNotificationSent,
      wasSoundPlayed: wasSoundPlayed ?? this.wasSoundPlayed,
      wasVibrationTriggered:
          wasVibrationTriggered ?? this.wasVibrationTriggered,
      timestamp: timestamp ?? this.timestamp,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'earthquake': {
        'id': earthquake.id,
        'magnitude': earthquake.magnitude,
        'location': earthquake.location,
        'latitude': earthquake.latitude,
        'longitude': earthquake.longitude,
        'depth': earthquake.depth,
        'dateTime': earthquake.dateTime.toIso8601String(),
        'source': earthquake.source,
      },
      'distanceFromUserKm': distanceFromUserKm,
      'nearestLocationName': nearestLocationName,
      'alertTime': alertTime.toIso8601String(),
      'severity': severity.name,
      'wasNotificationSent': wasNotificationSent,
      'wasSoundPlayed': wasSoundPlayed,
      'wasVibrationTriggered': wasVibrationTriggered,
      'timestamp': timestamp.toIso8601String(),
      'message': message,
      'isRead': isRead,
    };
  }

  factory EarthquakeAlert.fromJson(Map<String, dynamic> json) {
    final earthquakeData = json['earthquake'];
    return EarthquakeAlert(
      id: json['id'],
      earthquake: EarthquakeEntity(
        id: earthquakeData['id'] ?? '${earthquakeData['latitude']}_${earthquakeData['longitude']}_${earthquakeData['dateTime']}',
        magnitude: earthquakeData['magnitude']?.toDouble() ?? 0.0,
        location: earthquakeData['location'] ?? '',
        latitude: earthquakeData['latitude']?.toDouble() ?? 0.0,
        longitude: earthquakeData['longitude']?.toDouble() ?? 0.0,
        depth: earthquakeData['depth']?.toDouble() ?? 0.0,
        dateTime: DateTime.parse(earthquakeData['dateTime']),
        source: earthquakeData['source'] ?? '',
      ),
      distanceFromUserKm: json['distanceFromUserKm']?.toDouble() ?? 0.0,
      nearestLocationName: json['nearestLocationName'] ?? '',
      alertTime: DateTime.parse(json['alertTime']),
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
        orElse: () => AlertSeverity.medium,
      ),
      wasNotificationSent: json['wasNotificationSent'] ?? false,
      wasSoundPlayed: json['wasSoundPlayed'] ?? false,
      wasVibrationTriggered: json['wasVibrationTriggered'] ?? false,
      timestamp: DateTime.parse(json['timestamp']),
      message: json['message'] ?? '',
      isRead: json['isRead'] ?? false,
    );
  }

  String get alertMessage {
    switch (severity) {
      case AlertSeverity.critical:
        return '🚨 KRİTİK DEPREM UYARISI!\n'
            'Büyüklük: ${earthquake.magnitude}\n'
            'Konum: ${earthquake.location}\n'
            'Uzaklık: ${distanceFromUserKm.toStringAsFixed(1)} km\n'
            'HEMEN GÜVENLİ ALANA GEÇİN!';
      case AlertSeverity.high:
        return '⚠️ YÜKSEK DEPREM UYARISI\n'
            'Büyüklük: ${earthquake.magnitude}\n'
            'Konum: ${earthquake.location}\n'
            'Uzaklık: ${distanceFromUserKm.toStringAsFixed(1)} km\n'
            'Dikkatli olun ve hazırlıklı olun.';
      case AlertSeverity.medium:
        return '📍 Deprem Bildirimi\n'
            'Büyüklük: ${earthquake.magnitude}\n'
            'Konum: ${earthquake.location}\n'
            'Uzaklık: ${distanceFromUserKm.toStringAsFixed(1)} km';
      case AlertSeverity.low:
        return 'ℹ️ Hafif Deprem\n'
            'Büyüklük: ${earthquake.magnitude}\n'
            'Konum: ${earthquake.location}\n'
            'Uzaklık: ${distanceFromUserKm.toStringAsFixed(1)} km';
    }
  }

  String get shortAlertMessage {
    return 'M${earthquake.magnitude} deprem - ${distanceFromUserKm.toStringAsFixed(0)}km uzakta';
  }
}
