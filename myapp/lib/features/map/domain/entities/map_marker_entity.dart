class MapMarkerEntity {
  final String id;
  final double latitude;
  final double longitude;
  final String title;
  final String description;
  final double magnitude;
  final DateTime timestamp;
  final String location;

  const MapMarkerEntity({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.description,
    required this.magnitude,
    required this.timestamp,
    required this.location,
  });
}