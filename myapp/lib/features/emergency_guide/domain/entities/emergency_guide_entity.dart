class EmergencyGuideEntity {
  final String id;
  final String title;
  final String description;
  final String icon;
  final List<String> steps;
  final String category;
  final int priority;

  const EmergencyGuideEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.steps,
    required this.category,
    required this.priority,
  });
}

class SafeAreaEntity {
  final String id;
  final String name;
  final String type;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final int capacity;
  final bool isOpen24h;

  const SafeAreaEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.capacity,
    required this.isOpen24h,
  });

  String get distanceText {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).toInt()} m';
    } else {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
  }

  String get typeIcon {
    switch (type) {
      case 'park': return '🏞️';
      case 'school': return '🏫';
      case 'hospital': return '🏥';
      case 'stadium': return '🏟️';
      case 'square': return '🏛️';
      default: return '📍';
    }
  }
}