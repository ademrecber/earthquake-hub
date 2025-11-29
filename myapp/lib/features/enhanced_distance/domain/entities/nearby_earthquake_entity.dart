import '../../../../core/utils/time_utils.dart';

class NearbyEarthquakeEntity {
  final String id;
  final double magnitude;
  final String location;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String riskLevel;
  final bool isRecent;

  const NearbyEarthquakeEntity({
    required this.id,
    required this.magnitude,
    required this.location,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.riskLevel,
    required this.isRecent,
  });

  String get distanceText {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).toInt()} m';
    } else if (distanceKm < 10) {
      return '${distanceKm.toStringAsFixed(1)} km';
    } else {
      return '${distanceKm.toInt()} km';
    }
  }

  String get timeAgo {
    return TimeUtils.getTimeAgo(timestamp);
  }

  String get riskColor {
    switch (riskLevel) {
      case 'high': return '#FF5252';
      case 'medium': return '#FF9800';
      case 'low': return '#4CAF50';
      default: return '#9E9E9E';
    }
  }
}