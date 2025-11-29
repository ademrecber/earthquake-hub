import '../../domain/entities/saved_location.dart';

abstract class MultiLocationEvent {}

class LoadLocationsEvent extends MultiLocationEvent {}

class AddLocationEvent extends MultiLocationEvent {
  final String name;
  final double latitude;
  final double longitude;
  final LocationType type;

  AddLocationEvent({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.type,
  });
}

class UpdateLocationEvent extends MultiLocationEvent {
  final SavedLocation location;

  UpdateLocationEvent(this.location);
}

class DeleteLocationEvent extends MultiLocationEvent {
  final String id;

  DeleteLocationEvent(this.id);
}

class ToggleLocationActiveEvent extends MultiLocationEvent {
  final String id;

  ToggleLocationActiveEvent(this.id);
}

class SetActiveLocationEvent extends MultiLocationEvent {
  final String id;

  SetActiveLocationEvent(this.id);
}