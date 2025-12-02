/// SOS Bloc Events
abstract class SosEvent {}

/// Aktif SOS çağrısını yükle
class LoadActiveSosCall extends SosEvent {}

/// Belirli bir kullanıcının aktif SOS çağrısını yükle
class LoadActiveSosCallForUser extends SosEvent {
  final String userId;

  LoadActiveSosCallForUser(this.userId);
}

/// SOS çağrısı gönder
class SendSosCall extends SosEvent {
  final String userName;
  final String phone;
  final String? message;
  final double latitude;
  final double longitude;

  SendSosCall({
    required this.userName,
    required this.phone,
    this.message,
    required this.latitude,
    required this.longitude,
  });
}

/// Yakındaki SOS çağrılarını yükle
class LoadNearbySosCalls extends SosEvent {
  final double latitude;
  final double longitude;
  final double radiusKm;

  LoadNearbySosCalls({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 30.0,
  });
}

/// Yardım kabul et
class AcceptHelp extends SosEvent {
  final String callId;

  AcceptHelp(this.callId);
}

/// Yardımı onayla
class ConfirmHelp extends SosEvent {
  final String callId;

  ConfirmHelp(this.callId);
}

/// SOS çağrısını iptal et
class CancelSosCall extends SosEvent {
  final String callId;

  CancelSosCall(this.callId);
}

/// SOS çağrısını tamamla
class CompleteSosCall extends SosEvent {
  final String callId;

  CompleteSosCall(this.callId);
}

/// Konum güncelle
class UpdateLocation extends SosEvent {
  final String callId;
  final double latitude;
  final double longitude;

  UpdateLocation({
    required this.callId,
    required this.latitude,
    required this.longitude,
  });
}

/// Geçmiş SOS çağrılarını yükle (Premium kullanıcılar için)
class LoadSosHistory extends SosEvent {}

/// Yakındaki SOS çağrılarını canlı dinle (Realtime stream)
class WatchNearbySosCalls extends SosEvent {
  final double latitude;
  final double longitude;
  final double radiusKm;

  WatchNearbySosCalls({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 30.0,
  });
}

