import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/map_marker_entity.dart';
import '../../domain/usecases/get_earthquake_markers_usecase.dart';

// Events
abstract class MapEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadEarthquakeMarkers extends MapEvent {
  final String? country;
  final double? minMagnitude;
  final double? userLatitude;
  final double? userLongitude;
  final double? radiusKm;

  LoadEarthquakeMarkers({
    this.country,
    this.minMagnitude,
    this.userLatitude,
    this.userLongitude,
    this.radiusKm,
  });

  @override
  List<Object?> get props => [country, minMagnitude, userLatitude, userLongitude, radiusKm];
}

// States
abstract class MapState extends Equatable {
  @override
  List<Object?> get props => [];
}

class MapInitial extends MapState {}

class MapLoading extends MapState {}

class MapLoaded extends MapState {
  final List<MapMarkerEntity> markers;

  MapLoaded({required this.markers});

  @override
  List<Object?> get props => [markers];
}

class MapError extends MapState {
  final String message;

  MapError({required this.message});

  @override
  List<Object?> get props => [message];
}

// BLoC
class MapBloc extends Bloc<MapEvent, MapState> {
  final GetEarthquakeMarkersUseCase getEarthquakeMarkersUseCase;

  MapBloc({required this.getEarthquakeMarkersUseCase}) : super(MapInitial()) {
    on<LoadEarthquakeMarkers>(_onLoadEarthquakeMarkers);
  }

  Future<void> _onLoadEarthquakeMarkers(
    LoadEarthquakeMarkers event,
    Emitter<MapState> emit,
  ) async {
    emit(MapLoading());
    try {
      final markers = await getEarthquakeMarkersUseCase(
        country: event.country,
        minMagnitude: event.minMagnitude,
        userLatitude: event.userLatitude,
        userLongitude: event.userLongitude,
        radiusKm: event.radiusKm,
      );
      emit(MapLoaded(markers: markers));
    } catch (e) {
      emit(MapError(message: e.toString()));
    }
  }
}