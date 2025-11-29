class EarthquakeDetailsEntity {
  final String earthquakeId;
  final double depth;
  final String depthCategory;
  final String? faultLine;
  final String? region;
  final List<AftershockEntity> aftershocks;
  final EarthquakeHistoryEntity? history;
  final String intensity;
  final String? tsunamiRisk;

  const EarthquakeDetailsEntity({
    required this.earthquakeId,
    required this.depth,
    required this.depthCategory,
    this.faultLine,
    this.region,
    required this.aftershocks,
    this.history,
    required this.intensity,
    this.tsunamiRisk,
  });

  String get depthDescription {
    if (depth <= 10) return 'Yüzeysel';
    if (depth <= 70) return 'Sığ';
    if (depth <= 300) return 'Orta';
    return 'Derin';
  }

  String get riskLevel {
    if (depth <= 10) return 'Yüksek Risk';
    if (depth <= 70) return 'Orta Risk';
    return 'Düşük Risk';
  }
}

class AftershockEntity {
  final String id;
  final double magnitude;
  final DateTime dateTime;
  final double probability;

  const AftershockEntity({
    required this.id,
    required this.magnitude,
    required this.dateTime,
    required this.probability,
  });
}

class EarthquakeHistoryEntity {
  final List<HistoricalEarthquakeEntity> nearbyEarthquakes;
  final int totalCount;
  final double averageMagnitude;
  final DateTime? lastMajorEarthquake;

  const EarthquakeHistoryEntity({
    required this.nearbyEarthquakes,
    required this.totalCount,
    required this.averageMagnitude,
    this.lastMajorEarthquake,
  });
}

class HistoricalEarthquakeEntity {
  final double magnitude;
  final DateTime dateTime;
  final double distance;

  const HistoricalEarthquakeEntity({
    required this.magnitude,
    required this.dateTime,
    required this.distance,
  });
}