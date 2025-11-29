import '../../domain/entities/saved_location.dart';

abstract class MultiLocationState {}

class MultiLocationInitial extends MultiLocationState {}

class MultiLocationLoading extends MultiLocationState {}

class MultiLocationLoaded extends MultiLocationState {
  final List<SavedLocation> locations;
  final SavedLocation? activeLocation;

  MultiLocationLoaded({
    required this.locations,
    this.activeLocation,
  });
}

class MultiLocationError extends MultiLocationState {
  final String message;

  MultiLocationError(this.message);
}

class MultiLocationOperationSuccess extends MultiLocationState {
  final String message;

  MultiLocationOperationSuccess(this.message);
}