import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/location_settings_entity.dart';
import '../../domain/usecases/get_location_settings_usecase.dart';
import '../../domain/usecases/save_location_settings_usecase.dart';
import '../../domain/usecases/get_current_location_usecase.dart';

// Events
abstract class LocationSettingsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadLocationSettings extends LocationSettingsEvent {}

class SaveLocationSettings extends LocationSettingsEvent {
  final LocationSettingsEntity settings;

  SaveLocationSettings({required this.settings});

  @override
  List<Object?> get props => [settings];
}

class GetCurrentLocation extends LocationSettingsEvent {}

class UpdateRadius extends LocationSettingsEvent {
  final double radius;

  UpdateRadius({required this.radius});

  @override
  List<Object?> get props => [radius];
}

class UpdateMinMagnitude extends LocationSettingsEvent {
  final double magnitude;

  UpdateMinMagnitude({required this.magnitude});

  @override
  List<Object?> get props => [magnitude];
}

class ToggleGps extends LocationSettingsEvent {
  final bool enabled;

  ToggleGps({required this.enabled});

  @override
  List<Object?> get props => [enabled];
}

class ToggleNotifications extends LocationSettingsEvent {
  final bool enabled;

  ToggleNotifications({required this.enabled});

  @override
  List<Object?> get props => [enabled];
}

class SetManualLocation extends LocationSettingsEvent {
  final String city;
  final double latitude;
  final double longitude;

  SetManualLocation({
    required this.city,
    required this.latitude,
    required this.longitude,
  });

  @override
  List<Object?> get props => [city, latitude, longitude];
}

// States
abstract class LocationSettingsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class LocationSettingsInitial extends LocationSettingsState {}

class LocationSettingsLoading extends LocationSettingsState {}

class LocationSettingsLoaded extends LocationSettingsState {
  final LocationSettingsEntity settings;

  LocationSettingsLoaded({required this.settings});

  @override
  List<Object?> get props => [settings];
}

class LocationSettingsError extends LocationSettingsState {
  final String message;

  LocationSettingsError({required this.message});

  @override
  List<Object?> get props => [message];
}

class LocationSettingsSaved extends LocationSettingsState {}

class CurrentLocationLoaded extends LocationSettingsState {
  final LocationSettingsEntity location;

  CurrentLocationLoaded({required this.location});

  @override
  List<Object?> get props => [location];
}

// BLoC
class LocationSettingsBloc extends Bloc<LocationSettingsEvent, LocationSettingsState> {
  final GetLocationSettingsUseCase getLocationSettingsUseCase;
  final SaveLocationSettingsUseCase saveLocationSettingsUseCase;
  final GetCurrentLocationUseCase getCurrentLocationUseCase;

  LocationSettingsEntity? _currentSettings;

  LocationSettingsBloc({
    required this.getLocationSettingsUseCase,
    required this.saveLocationSettingsUseCase,
    required this.getCurrentLocationUseCase,
  }) : super(LocationSettingsInitial()) {
    on<LoadLocationSettings>(_onLoadLocationSettings);
    on<SaveLocationSettings>(_onSaveLocationSettings);
    on<GetCurrentLocation>(_onGetCurrentLocation);
    on<UpdateRadius>(_onUpdateRadius);
    on<UpdateMinMagnitude>(_onUpdateMinMagnitude);
    on<ToggleGps>(_onToggleGps);
    on<ToggleNotifications>(_onToggleNotifications);
    on<SetManualLocation>(_onSetManualLocation);
  }

  Future<void> _onLoadLocationSettings(
    LoadLocationSettings event,
    Emitter<LocationSettingsState> emit,
  ) async {
    emit(LocationSettingsLoading());
    try {
      final settings = await getLocationSettingsUseCase();
      _currentSettings = settings;
      emit(LocationSettingsLoaded(settings: settings));
    } catch (e) {
      emit(LocationSettingsError(message: e.toString()));
    }
  }

  Future<void> _onSaveLocationSettings(
    SaveLocationSettings event,
    Emitter<LocationSettingsState> emit,
  ) async {
    try {
      await saveLocationSettingsUseCase(event.settings);
      _currentSettings = event.settings;
      emit(LocationSettingsSaved());
      emit(LocationSettingsLoaded(settings: event.settings));
    } catch (e) {
      emit(LocationSettingsError(message: e.toString()));
    }
  }

  Future<void> _onGetCurrentLocation(
    GetCurrentLocation event,
    Emitter<LocationSettingsState> emit,
  ) async {
    // BLoC kapalıysa işlemi iptal et (hot reload için)
    if (isClosed) return;
    
    emit(LocationSettingsLoading());
    try {
      final location = await getCurrentLocationUseCase();
      
      // BLoC hala açıksa emit et
      if (!isClosed) {
        emit(CurrentLocationLoaded(location: location));
      }
    } catch (e) {
      // BLoC hala açıksa hata göster
      if (!isClosed) {
        emit(LocationSettingsError(message: e.toString()));
      }
    }
  }

  Future<void> _onUpdateRadius(
    UpdateRadius event,
    Emitter<LocationSettingsState> emit,
  ) async {
    if (_currentSettings != null) {
      final updatedSettings = _currentSettings!.copyWith(radiusKm: event.radius);
      add(SaveLocationSettings(settings: updatedSettings));
    }
  }

  Future<void> _onUpdateMinMagnitude(
    UpdateMinMagnitude event,
    Emitter<LocationSettingsState> emit,
  ) async {
    if (_currentSettings != null) {
      final updatedSettings = _currentSettings!.copyWith(minMagnitude: event.magnitude);
      add(SaveLocationSettings(settings: updatedSettings));
    }
  }

  Future<void> _onToggleGps(
    ToggleGps event,
    Emitter<LocationSettingsState> emit,
  ) async {
    if (_currentSettings != null) {
      final updatedSettings = _currentSettings!.copyWith(
        isGpsEnabled: event.enabled,
        locationSource: event.enabled ? 'gps' : _currentSettings!.locationSource,
      );
      add(SaveLocationSettings(settings: updatedSettings));
    }
  }

  Future<void> _onToggleNotifications(
    ToggleNotifications event,
    Emitter<LocationSettingsState> emit,
  ) async {
    if (_currentSettings != null) {
      final updatedSettings = _currentSettings!.copyWith(isNotificationEnabled: event.enabled);
      add(SaveLocationSettings(settings: updatedSettings));
    }
  }

  Future<void> _onSetManualLocation(
    SetManualLocation event,
    Emitter<LocationSettingsState> emit,
  ) async {
    if (_currentSettings != null) {
      final updatedSettings = _currentSettings!.copyWith(
        city: event.city,
        latitude: event.latitude,
        longitude: event.longitude,
        locationSource: 'manual',
        isGpsEnabled: false,
      );
      add(SaveLocationSettings(settings: updatedSettings));
    }
  }
}