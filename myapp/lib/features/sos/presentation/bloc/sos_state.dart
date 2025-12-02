import '../../domain/entities/sos_call_entity.dart';

/// SOS Bloc States
abstract class SosState {
  // İşlem devam ediyor mu? (Loading göstergesi ve çift tıklama önleme için)
  bool get isSubmitting => false;
}

/// Initial state
class SosInitial extends SosState {}

/// Loading state
class SosLoading extends SosState {
  @override
  bool get isSubmitting => true;
}

/// Active SOS call loaded
class SosActiveCallLoaded extends SosState {
  final SosCallEntity sosCall;
  final bool submitting;

  SosActiveCallLoaded(this.sosCall, {this.submitting = false});
  
  @override
  bool get isSubmitting => submitting;
}

/// No active SOS call
class SosNoActiveCall extends SosState {
  final bool submitting;

  SosNoActiveCall({this.submitting = false});

  @override
  bool get isSubmitting => submitting;
}

/// Nearby SOS calls loaded
class SosNearbyCallsLoaded extends SosState {
  final List<SosCallEntity> sosCalls;
  final bool submitting;

  SosNearbyCallsLoaded(this.sosCalls, {this.submitting = false});

  @override
  bool get isSubmitting => submitting;
}

/// Active SOS call with nearby SOS calls loaded (optimized state)
class SosActiveCallWithNearbyLoaded extends SosState {
  final SosCallEntity activeSosCall;
  final List<SosCallEntity> nearbySosCalls;
  final bool submitting;

  SosActiveCallWithNearbyLoaded({
    required this.activeSosCall,
    required this.nearbySosCalls,
    this.submitting = false,
  });

  @override
  bool get isSubmitting => submitting;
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
class SosCallCancelled extends SosState {
  final String callId;
  
  SosCallCancelled(this.callId);
}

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

/// Yakındaki SOS çağrıları realtime güncellendi
class SosNearbyCallsUpdated extends SosState {
  final List<SosCallEntity> sosCalls;
  final bool submitting;

  SosNearbyCallsUpdated(this.sosCalls, {this.submitting = false});

  @override
  bool get isSubmitting => submitting;
}

