import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/sos_call_entity.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../presentation/services/sos_location_service.dart';
import 'sos_service.dart';
import 'dart:async';

/// MERKEZI SOS SERVİSİ - Tüm SOS işlemleri buradan yönetilir
/// Free ve Premium ayrımı, limit kontrolleri, senaryo yönetimi
class CentralSosService {
  final SosRepository _repository;
  final SosService _sosService;
  Timer? _locationUpdateTimer;

  CentralSosService({
    required SosRepository repository,
    required SosService sosService,
  })  : _repository = repository,
        _sosService = sosService;

  /// Kullanıcı ID'sini al (Premium veya Free)
  Future<String> _getUserId() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (isPremium) {
      final userId = PlatformAuthService.userId;
      if (userId == null) {
        throw Exception('Premium kullanıcılar için giriş yapmanız gerekiyor');
      }
      return userId;
    } else {
      // Free: Anonymous ID
      return await _sosService.canSendSos() 
          ? await _getOrCreateAnonymousUserId()
          : throw Exception('Günlük SOS hakkınızı kullandınız');
    }
  }

  /// Anonymous ID oluştur veya getir (Free kullanıcılar için)
  Future<String> _getOrCreateAnonymousUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? anonymousId = prefs.getString('anonymous_user_id');
      
      if (anonymousId == null || anonymousId.isEmpty) {
        anonymousId = 'anonymous_${DateTime.now().millisecondsSinceEpoch}';
        await prefs.setString('anonymous_user_id', anonymousId);
        debugPrint('✅ [CentralSOS] Yeni anonymous ID oluşturuldu: $anonymousId');
      }
      
      return anonymousId;
    } catch (e) {
      debugPrint('⚠️ [CentralSOS] Anonymous ID oluşturma hatası: $e');
      return 'anonymous_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  /// SOS gönderme - Tüm senaryoları handle eder
  /// 
  /// Senaryolar:
  /// 1. Free kullanıcı + Aktif SOS yok + Günlük limit yok → SOS gönder
  /// 2. Free kullanıcı + Aktif SOS var → Eski SOS'u iptal et, yeni gönder
  /// 3. Free kullanıcı + Günlük limit dolmuş → Hata
  /// 4. Premium kullanıcı + Aktif SOS yok → SOS gönder
  /// 5. Premium kullanıcı + Aktif SOS var → Eski SOS'u iptal et, yeni gönder (otomatik)
  Future<String> sendSosCall({
    required String userName,
    required String phone,
    String? message,
    double? latitude,
    double? longitude,
    bool fromEarthquakeAlert = false, // Deprem alert'ten mi geldi?
  }) async {
    try {
      // 1. Kullanıcı ID'sini al
      final userId = await _getUserId();
      final isPremium = PremiumManager.instance.isPremium;

      // 2. Konum al (verilmemişse)
      double finalLatitude = latitude ?? 0.0;
      double finalLongitude = longitude ?? 0.0;

      if (latitude == null || longitude == null) {
        final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
        final activeLocation = await multiLocationService.getActiveLocation();
        
        if (activeLocation == null) {
          throw Exception('Konum alınamadı. Lütfen konum iznini kontrol edin.');
        }
        
        finalLatitude = activeLocation.latitude;
        finalLongitude = activeLocation.longitude;
      }

      // 3. Aktif SOS kontrolü
      SosCallEntity? activeCall;
      try {
        activeCall = await _sosService.getActiveSosCall();
      } catch (e) {
        debugPrint('⚠️ [CentralSOS] Aktif SOS kontrolü hatası (devam ediliyor): $e');
      }

      // 4. Senaryo yönetimi
      if (activeCall != null) {
        // Aktif SOS var - önce iptal et
        debugPrint('🔄 [CentralSOS] Aktif SOS bulundu, iptal ediliyor: ${activeCall.id}');
        
        if (isPremium) {
          // Premium: İptal et (geçmişe kaydedilir)
          await _repository.cancelSosCall(activeCall.id);
        } else {
          // Free: Sil (geçmişe kaydedilmez)
          await _repository.deleteSosCall(activeCall.id);
        }
        
        debugPrint('✅ [CentralSOS] Eski SOS iptal edildi/silindi');
      }

      // 5. Limit kontrolü (Free kullanıcılar için)
      if (!isPremium) {
        final canSend = await _sosService.canSendSos();
        if (!canSend) {
          throw Exception('Günlük SOS hakkınızı kullandınız. Premium\'a yükseltin.');
        }
      }

      // 6. Yeni SOS oluştur
      final now = DateTime.now();
      final expiresAt = isPremium 
          ? now.add(const Duration(hours: 24)) // Premium: 24 saat
          : now.add(const Duration(hours: 1)); // Free: 1 saat

      final sosCall = SosCallEntity(
        id: '',
        userId: userId,
        userName: userName,
        phone: phone,
        message: message,
        location: SosLocation(
          latitude: finalLatitude,
          longitude: finalLongitude,
        ),
        status: SosStatus.active,
        createdAt: now,
        updatedAt: now,
        helpAcceptedBy: [],
        helpConfirmedBy: [],
        isPremium: isPremium,
        expiresAt: expiresAt,
      );

      // 7. Veritabanına kaydet
      final callId = await _repository.createSosCall(sosCall);
      debugPrint('✅ [CentralSOS] Yeni SOS oluşturuldu: $callId');

      // 8. Premium kullanıcılar için konum güncelleme timer'ı başlat
      if (isPremium) {
        _startLocationUpdateTimer(callId);
      }

      // 9. Free kullanıcılar için günlük limit güncelle
      if (!isPremium) {
        final prefs = await SharedPreferences.getInstance();
        final today = DateTime.now().toIso8601String().split('T')[0];
        await prefs.setString('last_sos_date', today);
      }

      return callId;
    } catch (e) {
      debugPrint('❌ [CentralSOS] sendSosCall hatası: $e');
      rethrow;
    }
  }

  /// SOS iptal et - Premium için geçmişe kaydedilir
  Future<void> cancelSosCall(String callId) async {
    try {
      final isPremium = PremiumManager.instance.isPremium;
      
      if (isPremium) {
        // Premium: Status'u cancelled yap (geçmişe kaydedilir)
        await _repository.cancelSosCall(callId);
        debugPrint('✅ [CentralSOS] Premium kullanıcı SOS iptal edildi (geçmişe kaydedildi): $callId');
      } else {
        // Free: Sil (geçmişe kaydedilmez)
        await _repository.deleteSosCall(callId);
        debugPrint('✅ [CentralSOS] Free kullanıcı SOS silindi: $callId');
      }
      
      _stopLocationUpdateTimer();
    } catch (e) {
      debugPrint('❌ [CentralSOS] cancelSosCall hatası: $e');
      rethrow;
    }
  }

  /// SOS tamamla - Premium için geçmişe kaydedilir
  Future<void> completeSosCall(String callId) async {
    try {
      final isPremium = PremiumManager.instance.isPremium;
      
      if (isPremium) {
        // Premium: Status'u completed yap (geçmişe kaydedilir)
        await _repository.completeSosCall(callId);
        debugPrint('✅ [CentralSOS] Premium kullanıcı SOS tamamlandı (geçmişe kaydedildi): $callId');
      } else {
        // Free: Sil (geçmişe kaydedilmez)
        await _repository.deleteSosCall(callId);
        debugPrint('✅ [CentralSOS] Free kullanıcı SOS silindi: $callId');
      }
      
      _stopLocationUpdateTimer();
    } catch (e) {
      debugPrint('❌ [CentralSOS] completeSosCall hatası: $e');
      rethrow;
    }
  }

  /// Aktif SOS var mı kontrol et
  Future<bool> hasActiveSosCall() async {
    try {
      final activeCall = await _sosService.getActiveSosCall();
      return activeCall != null;
    } catch (e) {
      return false;
    }
  }

  /// Günlük limit kontrolü (Free kullanıcılar için)
  Future<bool> canSendSos() async {
    return await _sosService.canSendSos();
  }

  /// Konum güncelleme timer'ını başlat (Premium kullanıcılar için)
  void _startLocationUpdateTimer(String callId) {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 3), (timer) async {
      try {
        final locationService = SosLocationService();
        final position = await locationService.getCurrentLocation(forceRefresh: true);
        
        if (position != null) {
          await _repository.updateSosCallLocation(
            callId,
            SosLocation(
              latitude: position.latitude,
              longitude: position.longitude,
            ),
          );
        }
      } catch (e) {
        debugPrint('⚠️ [CentralSOS] Konum güncelleme hatası: $e');
      }
    });
  }

  /// Konum güncelleme timer'ını durdur
  void _stopLocationUpdateTimer() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }
}

