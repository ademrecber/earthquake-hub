import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/alert_criteria.dart';

// Events
abstract class AlertSettingsEvent {}

class LoadAlertSettings extends AlertSettingsEvent {}

class UpdateAlertSettings extends AlertSettingsEvent {
  final AlertCriteria criteria;
  UpdateAlertSettings(this.criteria);
}

// States
abstract class AlertSettingsState {}

class AlertSettingsInitial extends AlertSettingsState {}

class AlertSettingsLoading extends AlertSettingsState {}

class AlertSettingsLoaded extends AlertSettingsState {
  final AlertCriteria criteria;
  AlertSettingsLoaded(this.criteria);
}

class AlertSettingsError extends AlertSettingsState {
  final String message;
  AlertSettingsError(this.message);
}

// Bloc
class AlertSettingsBloc extends Bloc<AlertSettingsEvent, AlertSettingsState> {
  AlertSettingsBloc() : super(AlertSettingsInitial()) {
    on<LoadAlertSettings>(_onLoadSettings);
    on<UpdateAlertSettings>(_onUpdateSettings);
  }

  Future<void> _onLoadSettings(
    LoadAlertSettings event,
    Emitter<AlertSettingsState> emit,
  ) async {
    try {
      emit(AlertSettingsLoading());
      
      final prefs = await SharedPreferences.getInstance();
      final criteria = AlertCriteria(
        minMagnitude: prefs.getDouble('alert_magnitude') ?? 4.0,
        maxDistanceKm: prefs.getDouble('alert_distance') ?? 50.0,
        soundEnabled: prefs.getBool('alert_sound') ?? true,
        vibrationEnabled: prefs.getBool('alert_vibration') ?? true,
        pushNotificationEnabled: prefs.getBool('alert_push') ?? true,
        selectedSound: prefs.getString('alert_sound_type') ?? 'emergency_alert',
        monitoredLocationIds: [],
        isActive: prefs.getBool('alert_active') ?? true,
      );
      
      emit(AlertSettingsLoaded(criteria));
    } catch (e) {
      emit(AlertSettingsError('Ayarlar yüklenemedi: $e'));
    }
  }

  Future<void> _onUpdateSettings(
    UpdateAlertSettings event,
    Emitter<AlertSettingsState> emit,
  ) async {
    try {
      emit(AlertSettingsLoading());
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('alert_magnitude', event.criteria.minMagnitude);
      await prefs.setDouble('alert_distance', event.criteria.maxDistanceKm);
      await prefs.setBool('alert_sound', event.criteria.soundEnabled);
      await prefs.setBool('alert_vibration', event.criteria.vibrationEnabled);
      await prefs.setBool('alert_push', event.criteria.pushNotificationEnabled);
      await prefs.setString('alert_sound_type', event.criteria.selectedSound);
      await prefs.setBool('alert_active', event.criteria.isActive);
      
      emit(AlertSettingsLoaded(event.criteria));
    } catch (e) {
      emit(AlertSettingsError('Ayarlar kaydedilemedi: $e'));
    }
  }
}