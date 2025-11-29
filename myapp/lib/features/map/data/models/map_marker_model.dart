import '../../domain/entities/map_marker_entity.dart';

class MapMarkerModel extends MapMarkerEntity {
  const MapMarkerModel({
    required super.id,
    required super.latitude,
    required super.longitude,
    required super.title,
    required super.description,
    required super.magnitude,
    required super.timestamp,
    required super.location,
  });

  factory MapMarkerModel.fromEarthquakeModel(earthquake) {
    return MapMarkerModel(
      id: earthquake.id,
      latitude: earthquake.latitude,
      longitude: earthquake.longitude,
      title: 'M${earthquake.magnitude} - ${earthquake.location}',
      description: earthquake.location,
      magnitude: earthquake.magnitude,
      timestamp: earthquake.dateTime,
      location: earthquake.location,
    );
  }
}