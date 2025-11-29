import 'package:equatable/equatable.dart';

class EarthquakeModel extends Equatable {
  final String id;
  final double magnitude;
  final String location;
  final DateTime dateTime;
  final double latitude;
  final double longitude;
  final double depth;
  final String source;
  final double? distance;

  const EarthquakeModel({
    required this.id,
    required this.magnitude,
    required this.location,
    required this.dateTime,
    required this.latitude,
    required this.longitude,
    required this.depth,
    required this.source,
    this.distance,
  });

  factory EarthquakeModel.fromAfadJson(Map<String, dynamic> json) {
    return EarthquakeModel(
      id: json['eventID']?.toString() ?? '',
      magnitude: double.tryParse(json['mag']?.toString() ?? '0') ?? 0.0,
      location: json['location']?.toString() ?? '',
      dateTime: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      latitude: double.tryParse(json['latitude']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? '0') ?? 0.0,
      depth: double.tryParse(json['depth']?.toString() ?? '0') ?? 0.0,
      source: 'AFAD',
    );
  }

  factory EarthquakeModel.fromUsgsJson(Map<String, dynamic> json) {
    final properties = json['properties'] ?? {};
    final geometry = json['geometry'] ?? {};
    final coordinates = geometry['coordinates'] ?? [];
    
    return EarthquakeModel(
      id: json['id']?.toString() ?? '',
      magnitude: double.tryParse(properties['mag']?.toString() ?? '0') ?? 0.0,
      location: properties['place']?.toString() ?? '',
      dateTime: DateTime.fromMillisecondsSinceEpoch(
        properties['time'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
      latitude: double.tryParse(coordinates.length > 1 ? coordinates[1]?.toString() ?? '0' : '0') ?? 0.0,
      longitude: double.tryParse(coordinates.isNotEmpty ? coordinates[0]?.toString() ?? '0' : '0') ?? 0.0,
      depth: double.tryParse(coordinates.length > 2 ? coordinates[2]?.toString() ?? '0' : '0') ?? 0.0,
      source: 'USGS',
    );
  }

  EarthquakeModel copyWith({
    String? id,
    double? magnitude,
    String? location,
    DateTime? dateTime,
    double? latitude,
    double? longitude,
    double? depth,
    String? source,
    double? distance,
  }) {
    return EarthquakeModel(
      id: id ?? this.id,
      magnitude: magnitude ?? this.magnitude,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      depth: depth ?? this.depth,
      source: source ?? this.source,
      distance: distance ?? this.distance,
    );
  }

  @override
  List<Object?> get props => [
        id,
        magnitude,
        location,
        dateTime,
        latitude,
        longitude,
        depth,
        source,
        distance,
      ];
}