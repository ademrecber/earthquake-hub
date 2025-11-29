import 'package:equatable/equatable.dart';

class EarthquakeEntity extends Equatable {
  final String id;
  final double magnitude;
  final String location;
  final DateTime dateTime;
  final double latitude;
  final double longitude;
  final double depth;
  final String source;
  final double? distance;

  const EarthquakeEntity({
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