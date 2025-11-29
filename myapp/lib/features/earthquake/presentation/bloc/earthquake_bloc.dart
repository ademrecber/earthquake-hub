import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/earthquake_entity.dart';
import '../../domain/usecases/get_earthquakes_usecase.dart';

// Events
abstract class EarthquakeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadEarthquakes extends EarthquakeEvent {
  final double? minMagnitude;
  final int? limit;
  final String? country;
  final List<String>? networks;

  LoadEarthquakes({this.minMagnitude, this.limit, this.country, this.networks});

  @override
  List<Object?> get props => [minMagnitude, limit, country, networks];
}

class RefreshEarthquakes extends EarthquakeEvent {}

class LoadAfadV2Realtime extends EarthquakeEvent {
  final double magnitude;
  LoadAfadV2Realtime({this.magnitude = 2.0});
  
  @override
  List<Object?> get props => [magnitude];
}

// States
abstract class EarthquakeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class EarthquakeInitial extends EarthquakeState {}

class EarthquakeLoading extends EarthquakeState {}

class EarthquakeLoaded extends EarthquakeState {
  final List<EarthquakeEntity> earthquakes;

  EarthquakeLoaded({required this.earthquakes});

  @override
  List<Object?> get props => [earthquakes];
}

class EarthquakeError extends EarthquakeState {
  final String message;

  EarthquakeError({required this.message});

  @override
  List<Object?> get props => [message];
}

// Bloc
class EarthquakeBloc extends Bloc<EarthquakeEvent, EarthquakeState> {
  final GetEarthquakesUseCase getEarthquakesUseCase;

  EarthquakeBloc({required this.getEarthquakesUseCase}) : super(EarthquakeInitial()) {
    on<LoadEarthquakes>(_onLoadEarthquakes);
    on<RefreshEarthquakes>(_onRefreshEarthquakes);
    on<LoadAfadV2Realtime>(_onLoadAfadV2Realtime);
  }

  Future<void> _onLoadEarthquakes(
    LoadEarthquakes event,
    Emitter<EarthquakeState> emit,
  ) async {
    // Önce loading state'ini emit et ki eski liste temizlensin
    emit(EarthquakeLoading());
    
    try {
      // BLoC: Loading earthquakes
      
      // Yeni verileri çek
      final earthquakes = await getEarthquakesUseCase(
        minMagnitude: event.minMagnitude,
        limit: event.limit,
        country: event.country,
        networks: event.networks,
      );
      
      // BLoC: Earthquakes loaded
      
      // Yeni listeyi emit et
      emit(EarthquakeLoaded(earthquakes: List.from(earthquakes)));
    } catch (e) {
      // BLoC: Error loading earthquakes
      emit(EarthquakeError(message: e.toString()));
    }
  }

  Future<void> _onRefreshEarthquakes(
    RefreshEarthquakes event,
    Emitter<EarthquakeState> emit,
  ) async {
    try {
      final earthquakes = await getEarthquakesUseCase();
      emit(EarthquakeLoaded(earthquakes: earthquakes));
    } catch (e) {
      emit(EarthquakeError(message: e.toString()));
    }
  }

  Future<void> _onLoadAfadV2Realtime(
    LoadAfadV2Realtime event,
    Emitter<EarthquakeState> emit,
  ) async {
    emit(EarthquakeLoading());
    // BLoC: AFAD v2 Real-time loading

    try {
      // AFAD v2 için özel çağrı (Türkiye)
      final earthquakes = await getEarthquakesUseCase(
        minMagnitude: event.magnitude,
        country: 'TR', // Türkiye için AFAD v2
        networks: ['AFAD'], // Sadece AFAD
        limit: 50,
      );

      // BLoC: AFAD v2 earthquakes loaded
      emit(EarthquakeLoaded(earthquakes: List.from(earthquakes)));

      // Kritik depremler için bildirim kontrolü
      for (final earthquake in earthquakes) {
        if (earthquake.magnitude >= event.magnitude) {
          // Kritik deprem tespit edildi
          // Burada bildirim servisi çağrılabilir
        }
      }
    } catch (e) {
      // BLoC: AFAD v2 loading error
      emit(EarthquakeError(message: e.toString()));
    }
  }
}