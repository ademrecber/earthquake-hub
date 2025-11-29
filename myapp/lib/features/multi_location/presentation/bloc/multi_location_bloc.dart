import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/services/multi_location_service.dart';
import 'multi_location_event.dart';
import 'multi_location_state.dart';

class MultiLocationBloc extends Bloc<MultiLocationEvent, MultiLocationState> {
  final MultiLocationService _service;

  MultiLocationBloc(this._service) : super(MultiLocationInitial()) {
    on<LoadLocationsEvent>(_onLoadLocations);
    on<AddLocationEvent>(_onAddLocation);
    on<UpdateLocationEvent>(_onUpdateLocation);
    on<DeleteLocationEvent>(_onDeleteLocation);
    on<ToggleLocationActiveEvent>(_onToggleLocationActive);
    on<SetActiveLocationEvent>(_onSetActiveLocation);
  }

  Future<void> _onLoadLocations(
    LoadLocationsEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    emit(MultiLocationLoading());
    try {
      final locations = await _service.getAllLocations();
      final activeLocation = await _service.getActiveLocation();
      
      emit(MultiLocationLoaded(
        locations: locations,
        activeLocation: activeLocation,
      ));
    } catch (e) {
      emit(MultiLocationError('Failed to load locations: $e'));
    }
  }

  Future<void> _onAddLocation(
    AddLocationEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    try {
      // BLoC: Adding location
      await _service.addLocation(
        name: event.name,
        latitude: event.latitude,
        longitude: event.longitude,
        type: event.type,
      );
      
      // BLoC: Location added successfully
      emit(MultiLocationOperationSuccess('Konum başarıyla eklendi'));
      add(LoadLocationsEvent());
    } catch (e) {
      // BLoC: Add location error
      emit(MultiLocationError('Konum eklenemedi: $e'));
    }
  }

  Future<void> _onUpdateLocation(
    UpdateLocationEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    try {
      await _service.updateLocation(event.location);
      emit(MultiLocationOperationSuccess('Location updated successfully'));
      add(LoadLocationsEvent());
    } catch (e) {
      emit(MultiLocationError('Failed to update location: $e'));
    }
  }

  Future<void> _onDeleteLocation(
    DeleteLocationEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    try {
      await _service.deleteLocation(event.id);
      emit(MultiLocationOperationSuccess('Location deleted successfully'));
      add(LoadLocationsEvent());
    } catch (e) {
      emit(MultiLocationError('Failed to delete location: $e'));
    }
  }

  Future<void> _onToggleLocationActive(
    ToggleLocationActiveEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    try {
      await _service.toggleLocationActive(event.id);
      add(LoadLocationsEvent());
    } catch (e) {
      emit(MultiLocationError('Failed to toggle location: $e'));
    }
  }

  Future<void> _onSetActiveLocation(
    SetActiveLocationEvent event,
    Emitter<MultiLocationState> emit,
  ) async {
    try {
      await _service.setActiveLocation(event.id);
      emit(MultiLocationOperationSuccess('Active location set'));
      add(LoadLocationsEvent());
    } catch (e) {
      emit(MultiLocationError('Failed to set active location: $e'));
    }
  }
}