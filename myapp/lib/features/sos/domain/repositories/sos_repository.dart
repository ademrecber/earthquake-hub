import '../entities/sos_call_entity.dart';

/// SOS repository interface
abstract class SosRepository {
  /// Aktif SOS çağrılarını getir (30 km yakındakiler için)
  Future<List<SosCallEntity>> getActiveSosCalls({
    required double latitude,
    required double longitude,
    required double radiusKm,
  });

  /// Kullanıcının aktif SOS çağrısını getir
  Future<SosCallEntity?> getUserActiveSosCall(String userId);

  /// Kullanıcının tüm SOS çağrılarını getir (premium için)
  Future<List<SosCallEntity>> getUserSosCalls(String userId);

  /// Kullanıcının belirli bir tarihteki SOS çağrılarını getir (free kullanıcı limit kontrolü için)
  Future<List<SosCallEntity>> getUserSosCallsByDate(String userId, String date);

  /// SOS çağrısı oluştur
  Future<String> createSosCall(SosCallEntity sosCall);

  /// SOS çağrısı güncelle
  Future<void> updateSosCall(SosCallEntity sosCall);

  /// SOS çağrısı konumunu güncelle (3 dakikada bir)
  Future<void> updateSosCallLocation(String callId, SosLocation location);

  /// Yardım kabul et
  Future<void> acceptHelp(String callId, String userId);

  /// Yardımı onayla
  Future<void> confirmHelp(String callId, String userId);

  /// SOS çağrısını iptal et
  Future<void> cancelSosCall(String callId);

  /// SOS çağrısını tamamla
  Future<void> completeSosCall(String callId);

  /// SOS çağrısını sil (free kullanıcılar için)
  Future<void> deleteSosCall(String callId);

  /// Aktif SOS çağrılarını dinle (realtime)
  Stream<List<SosCallEntity>> watchActiveSosCalls({
    required double latitude,
    required double longitude,
    required double radiusKm,
  });
}

