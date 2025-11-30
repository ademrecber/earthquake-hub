import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/safe_area_entity.dart';
import '../../domain/repositories/safe_area_repository.dart';

/// Safe Area Events
abstract class SafeAreaEvent extends Equatable {
  const SafeAreaEvent();

  @override
  List<Object?> get props => [];
}

class LoadNearbySafeAreas extends SafeAreaEvent {
  final double latitude;
  final double longitude;
  final double radiusKm;

  const LoadNearbySafeAreas({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 5.0,
  });

  @override
  List<Object?> get props => [latitude, longitude, radiusKm];
}

class LoadSafeAreasByType extends SafeAreaEvent {
  final double latitude;
  final double longitude;
  final List<String> types;
  final double radiusKm;

  const LoadSafeAreasByType({
    required this.latitude,
    required this.longitude,
    required this.types,
    this.radiusKm = 5.0,
  });

  @override
  List<Object?> get props => [latitude, longitude, types, radiusKm];
}

class RefreshSafeAreas extends SafeAreaEvent {
  final double latitude;
  final double longitude;
  final double radiusKm;

  const RefreshSafeAreas({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 5.0,
  });

  @override
  List<Object?> get props => [latitude, longitude, radiusKm];
}

/// Safe Area States
abstract class SafeAreaState extends Equatable {
  const SafeAreaState();

  @override
  List<Object?> get props => [];
}

class SafeAreaInitial extends SafeAreaState {}

class SafeAreaLoading extends SafeAreaState {}

class SafeAreaLoaded extends SafeAreaState {
  final List<SafeAreaEntity> safeAreas;

  const SafeAreaLoaded(this.safeAreas);

  @override
  List<Object?> get props => [safeAreas];
}

class SafeAreaError extends SafeAreaState {
  final String message;

  const SafeAreaError(this.message);

  @override
  List<Object?> get props => [message];
}

/// Safe Area Bloc
class SafeAreaBloc extends Bloc<SafeAreaEvent, SafeAreaState> {
  final SafeAreaRepository repository;

  SafeAreaBloc({required this.repository}) : super(SafeAreaInitial()) {
    on<LoadNearbySafeAreas>(_onLoadNearbySafeAreas);
    on<LoadSafeAreasByType>(_onLoadSafeAreasByType);
    on<RefreshSafeAreas>(_onRefreshSafeAreas);
  }

  Future<void> _onLoadNearbySafeAreas(
    LoadNearbySafeAreas event,
    Emitter<SafeAreaState> emit,
  ) async {
    if (kDebugMode) {
      debugPrint('🔄 [SafeAreaBloc] LoadNearbySafeAreas event: lat=${event.latitude}, lng=${event.longitude}, radius=${event.radiusKm}');
    }
    
    emit(SafeAreaLoading());

    try {
      final safeAreas = await repository.getNearbySafeAreas(
        latitude: event.latitude,
        longitude: event.longitude,
        radiusKm: event.radiusKm,
      );

      if (kDebugMode) {
        debugPrint('✅ [SafeAreaBloc] ${safeAreas.length} güvenli alan bulundu, SafeAreaLoaded emit ediliyor');
      }

      emit(SafeAreaLoaded(safeAreas));
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [SafeAreaBloc] Hata: $e');
        debugPrint('📚 Stack trace: $stackTrace');
      }
      emit(SafeAreaError('Güvenli alanlar yüklenirken hata oluştu: $e'));
    }
  }

  Future<void> _onLoadSafeAreasByType(
    LoadSafeAreasByType event,
    Emitter<SafeAreaState> emit,
  ) async {
    emit(SafeAreaLoading());

    try {
      final safeAreas = await repository.getSafeAreasByType(
        latitude: event.latitude,
        longitude: event.longitude,
        types: event.types,
        radiusKm: event.radiusKm,
      );

      emit(SafeAreaLoaded(safeAreas));
    } catch (e) {
      emit(SafeAreaError('Güvenli alanlar yüklenirken hata oluştu: $e'));
    }
  }

  Future<void> _onRefreshSafeAreas(
    RefreshSafeAreas event,
    Emitter<SafeAreaState> emit,
  ) async {
    emit(SafeAreaLoading());

    try {
      // Clear cache and fetch fresh data
      final safeAreas = await repository.getNearbySafeAreas(
        latitude: event.latitude,
        longitude: event.longitude,
        radiusKm: event.radiusKm,
      );

      emit(SafeAreaLoaded(safeAreas));
    } catch (e) {
      emit(SafeAreaError('Güvenli alanlar yenilenirken hata oluştu: $e'));
    }
  }
}

