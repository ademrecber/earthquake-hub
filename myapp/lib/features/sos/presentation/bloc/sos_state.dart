import '../../domain/entities/sos_call_entity.dart';

/// SOS Bloc States
abstract class SosState {}

/// Initial state
class SosInitial extends SosState {}

/// Loading state
class SosLoading extends SosState {}

/// Active SOS call loaded
class SosActiveCallLoaded extends SosState {
  final SosCallEntity sosCall;

  SosActiveCallLoaded(this.sosCall);
}

/// No active SOS call
class SosNoActiveCall extends SosState {}

/// Nearby SOS calls loaded
class SosNearbyCallsLoaded extends SosState {
  final List<SosCallEntity> sosCalls;

  SosNearbyCallsLoaded(this.sosCalls);
}

/// Active SOS call with nearby SOS calls loaded (optimized state)
class SosActiveCallWithNearbyLoaded extends SosState {
  final SosCallEntity activeSosCall;
  final List<SosCallEntity> nearbySosCalls;

  SosActiveCallWithNearbyLoaded({
    required this.activeSosCall,
    required this.nearbySosCalls,
  });
}

/// SOS call sent successfully
class SosCallSent extends SosState {
  final String callId;

  SosCallSent(this.callId);
}

/// Help accepted
class SosHelpAccepted extends SosState {}

/// Help confirmed
class SosHelpConfirmed extends SosState {}

/// SOS call cancelled
class SosCallCancelled extends SosState {}

/// SOS call completed
class SosCallCompleted extends SosState {}

/// Error state
class SosError extends SosState {
  final String message;

  SosError(this.message);
}

/// Geçmiş SOS çağrıları yüklendi (Premium kullanıcılar için)
class SosHistoryLoaded extends SosState {
  final List<SosCallEntity> sosCalls;

  SosHistoryLoaded(this.sosCalls);
}

