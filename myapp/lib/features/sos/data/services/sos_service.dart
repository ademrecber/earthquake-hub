import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../../domain/entities/sos_call_entity.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../presentation/services/sos_location_service.dart';
import '../../../../core/services/service_locator.dart';
import '../../../group_system/domain/repositories/group_repository.dart';
import '../../../group_system/data/services/group_safety_status_service.dart';
import '../../../group_system/domain/entities/family_group.dart';
import 'dart:async';

/// SOS servisi - iş mantığı
class SosService {
  final SosRepository _repository;
  Timer? _locationUpdateTimer;

  SosService(this._repository);

  /// Free kullanıcı günlük limit kontrolü
  /// CRITICAL: Firebase'den kontrol et (uygulama sıfırlanınca da çalışsın)
  Future<bool> canSendSos() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (isPremium) return true; // Premium: sınırsız

    // Free: günde 1 kez - Firebase'den kontrol et
    try {
      final anonymousId = await _getOrCreateAnonymousUserId();
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      // Firebase'de bugün SOS gönderilmiş mi kontrol et
      final todaySosCalls = await _repository.getUserSosCallsByDate(anonymousId, today);
      
      // Bugün aktif veya tamamlanmış SOS var mı?
      final hasTodaySos = todaySosCalls.any((call) => 
        call.status == SosStatus.active || 
        call.status == SosStatus.helpComing
      );
      
      return !hasTodaySos;
    } catch (e) {
      // Firebase hatası - SharedPreferences'e fallback
      debugPrint('⚠️ [SOS] Firebase limit kontrolü hatası, SharedPreferences kullanılıyor: $e');
      final prefs = await SharedPreferences.getInstance();
      final lastSosDate = prefs.getString('last_sos_date');
      final today = DateTime.now().toIso8601String().split('T')[0];
      return lastSosDate != today;
    }
  }

  /// Free kullanıcılar için anonymous user ID oluştur veya mevcut olanı getir
  /// DISABLED: Firebase Anonymous Auth kaldırıldı - Supabase'e geçiş yaptık
  /// SharedPreferences kullanarak local'de saklanıyor
  Future<String> _getOrCreateAnonymousUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? anonymousId = prefs.getString('anonymous_user_id');
      
      if (anonymousId == null || anonymousId.isEmpty) {
        // Yeni anonymous ID oluştur
        anonymousId = 'anonymous_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
        await prefs.setString('anonymous_user_id', anonymousId);
        debugPrint('✅ [SOS] Yeni anonymous ID oluşturuldu: $anonymousId');
      }
      
      return anonymousId;
    } catch (e) {
      // Fallback: timestamp bazlı ID
      debugPrint('⚠️ [SOS] Anonymous ID oluşturma hatası, fallback kullanılıyor: $e');
      return 'anonymous_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
    }
  }

  /// SOS çağrısı gönder
  /// MERKEZI SERVİS: Tüm senaryoları handle eder
  /// - Aktif SOS varsa otomatik iptal edilir (Premium: geçmişe kaydedilir, Free: silinir)
  /// - Free kullanıcı günlük limit kontrolü yapılır
  /// - Premium kullanıcı sınırsız
  Future<String> sendSosCall({
    required String userName,
    required String phone,
    String? message,
    required double latitude,
    required double longitude,
    bool fromEarthquakeAlert = false, // Deprem alert'ten mi geldi?
  }) async {
    // 1. Limit kontrolü (Free kullanıcılar için)
    if (!await canSendSos()) {
      throw Exception('Günlük SOS hakkınızı kullandınız. Premium\'a yükseltin.');
    }

    // 2. Kullanıcı ID'sini al
    String userId;
    final isPremium = PremiumManager.instance.isPremium;
    
    if (isPremium) {
      // Premium: Giriş zorunlu (geçmiş kaydediliyor)
      final authUserId = PlatformAuthService.userId;
      if (authUserId == null) {
        throw Exception('Premium kullanıcılar için giriş yapmanız gerekiyor');
      }
      userId = authUserId;
    } else {
      // Free: Giriş zorunlu değil, anonymous ID kullan
      userId = await _getOrCreateAnonymousUserId();
    }

    // 3. Aktif SOS kontrolü - Varsa iptal et
    SosCallEntity? activeCall;
    try {
      activeCall = await getActiveSosCall();
      if (activeCall != null) {
        debugPrint('🔄 [SOS] Aktif SOS bulundu, iptal ediliyor: ${activeCall.id}');
        
        if (isPremium) {
          // Premium: İptal et (geçmişe kaydedilir)
          await _repository.cancelSosCall(activeCall.id);
          debugPrint('✅ [SOS] Premium kullanıcı - Eski SOS iptal edildi (geçmişe kaydedildi)');
        } else {
          // Free: Sil (geçmişe kaydedilmez)
          await _repository.deleteSosCall(activeCall.id);
          debugPrint('✅ [SOS] Free kullanıcı - Eski SOS silindi');
        }
        
        _stopLocationUpdateTimer(); // Eski timer'ı durdur
      }
    } catch (e) {
      debugPrint('⚠️ [SOS] Aktif SOS kontrolü hatası (devam ediliyor): $e');
    }

    // 4. Yeni SOS oluştur
    final now = DateTime.now();
    // Tüm kullanıcılar için 1 saat timeout (kullanıcı iptal etmedikçe)
    final expiresAt = now.add(const Duration(hours: 1));

    final sosCall = SosCallEntity(
      id: '',
      userId: userId,
      userName: userName,
      phone: phone,
      message: message,
      location: SosLocation(
        latitude: latitude,
        longitude: longitude,
      ),
      status: SosStatus.active,
      createdAt: now,
      updatedAt: now,
      helpAcceptedBy: [],
      helpConfirmedBy: [],
      isPremium: isPremium,
      expiresAt: expiresAt,
    );

    // 5. Veritabanına kaydet
    final callId = await _repository.createSosCall(sosCall);
    debugPrint('✅ [SOS] Yeni SOS oluşturuldu: $callId');

    // 6. Premium kullanıcılar için konum güncelleme timer'ı başlat
    if (isPremium) {
      _startLocationUpdateTimer(callId);
    }

    // 7. Free kullanıcılar için günlük limit güncelle
    if (!isPremium) {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().split('T')[0];
      await prefs.setString('last_sos_date', today);
      debugPrint('✅ [SOS] Free kullanıcı - Günlük limit güncellendi: $today');
    }

    // 8. GRUP ENTEGRASYONU: Premium kullanıcılar için tüm gruplarda durumu "needHelp" yap ve bildirim gönder
    if (isPremium && userId.isNotEmpty) {
      await _notifyGroupsAboutSOS(userId, userName, latitude, longitude);
    }

    return callId;
  }

  /// Konum güncelleme timer'ını başlat (3 dakikada bir)
  /// MERKEZI SERVIS: SosLocationService kullanılıyor
  void _startLocationUpdateTimer(String callId) {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 3), (timer) async {
      try {
        // Merkezi konum servisini kullan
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
        // Konum alınamadı - sessizce devam et
        debugPrint('⚠️ [SOS] Konum güncelleme hatası: $e');
      }
    });
  }

  /// Konum güncelleme timer'ını durdur
  void _stopLocationUpdateTimer() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }

  /// Kullanıcının aktif SOS çağrısını getir
  Future<SosCallEntity?> getActiveSosCall() async {
    final isPremium = PremiumManager.instance.isPremium;
    String userId;
    
    if (isPremium) {
      // Premium: Giriş yapılmış kullanıcı ID'si
      userId = PlatformAuthService.userId ?? '';
      if (userId.isEmpty) return null;
    } else {
      // Free: Anonymous ID
      userId = await _getOrCreateAnonymousUserId();
    }

    // Her iki durumda da Firebase'den getir
    final sosCall = await _repository.getUserActiveSosCall(userId);
    
    if (sosCall != null) {
      // Premium kullanıcılar için konum güncelleme timer'ı başlat
      if (isPremium) {
        _startLocationUpdateTimer(sosCall.id);
      }
      
      // Süresi dolmuş mu kontrol et (tüm kullanıcılar için - 1 saat sonra otomatik kapanır)
      if (sosCall.expiresAt != null && DateTime.now().isAfter(sosCall.expiresAt!)) {
        // Süresi dolmuş - Premium kullanıcılar için iptal et (geçmişe kaydedilir), Free için sil
        if (isPremium) {
          await _repository.cancelSosCall(sosCall.id);
          debugPrint('⏰ [SOS] Premium kullanıcı - SOS süresi doldu, iptal edildi (geçmişe kaydedildi)');
        } else {
          await _repository.deleteSosCall(sosCall.id);
          debugPrint('⏰ [SOS] Free kullanıcı - SOS süresi doldu, silindi');
        }
        _stopLocationUpdateTimer();
        return null;
      }
    }

    return sosCall;
  }

  /// Belirli bir kullanıcının aktif SOS çağrısını getir (grup sayfası için)
  Future<SosCallEntity?> getActiveSosCallForUser(String userId) async {
    return await _repository.getUserActiveSosCall(userId);
  }

  /// Yardım kabul et
  Future<void> acceptHelp(String callId) async {
    final userId = PlatformAuthService.userId;
    if (userId == null) {
      throw Exception('Giriş yapmanız gerekiyor');
    }

    await _repository.acceptHelp(callId, userId);
  }

  /// Yardımı onayla
  Future<void> confirmHelp(String callId) async {
    final userId = PlatformAuthService.userId;
    if (userId == null) {
      throw Exception('Giriş yapmanız gerekiyor');
    }

    await _repository.confirmHelp(callId, userId);
  }

  /// SOS çağrısını iptal et
  /// Free kullanıcılar için çağrı silinir, premium kullanıcılar için sadece status güncellenir
  Future<void> cancelSosCall(String callId) async {
    final isPremium = PremiumManager.instance.isPremium;
    
    // GRUP ENTEGRASYONU: Premium kullanıcılar için durumu "safe" yap
    String? userId;
    String? userName;
    if (isPremium) {
      userId = PlatformAuthService.userId;
      if (userId != null && userId.isNotEmpty) {
        // Aktif SOS çağrısını al (kullanıcı adı için)
        final activeSosCall = await getActiveSosCall();
        if (activeSosCall != null && activeSosCall.id == callId) {
          userName = activeSosCall.userName;
        }
      }
    }
    
    if (isPremium) {
      // Premium: Sadece status güncelle, veritabanında kalsın (geçmiş için)
      await _repository.cancelSosCall(callId);
    } else {
      // Free: Firebase'den sil (geçmiş olarak saklanmaz)
      await _repository.deleteSosCall(callId);
    }
    
    _stopLocationUpdateTimer();
    
    // GRUP ENTEGRASYONU: Premium kullanıcılar için gruplarda durumu "safe" yap
    if (isPremium && userId != null && userId.isNotEmpty && userName != null) {
      await _notifyGroupsAboutSOSResolved(userId, userName);
    }
  }

  /// SOS çağrısını tamamla
  /// Free kullanıcılar için çağrı silinir, premium kullanıcılar için sadece status güncellenir
  Future<void> completeSosCall(String callId) async {
    final isPremium = PremiumManager.instance.isPremium;
    
    // GRUP ENTEGRASYONU: Premium kullanıcılar için durumu "safe" yap
    String? userId;
    String? userName;
    if (isPremium) {
      userId = PlatformAuthService.userId;
      if (userId != null && userId.isNotEmpty) {
        // Aktif SOS çağrısını al (kullanıcı adı için)
        final activeSosCall = await getActiveSosCall();
        if (activeSosCall != null && activeSosCall.id == callId) {
          userName = activeSosCall.userName;
        }
      }
    }
    
    if (isPremium) {
      // Premium: Sadece status güncelle, veritabanında kalsın (geçmiş için)
      await _repository.completeSosCall(callId);
    } else {
      // Free: Firebase'den sil (geçmiş olarak saklanmaz)
      await _repository.deleteSosCall(callId);
    }
    
    _stopLocationUpdateTimer();
    
    // GRUP ENTEGRASYONU: Premium kullanıcılar için gruplarda durumu "safe" yap
    if (isPremium && userId != null && userId.isNotEmpty && userName != null) {
      await _notifyGroupsAboutSOSResolved(userId, userName);
    }
  }

  /// Yakındaki aktif SOS çağrılarını getir (kullanıcının kendi çağrısı hariç)
  Future<List<SosCallEntity>> getNearbySosCalls({
    required double latitude,
    required double longitude,
    double radiusKm = 30.0,
  }) async {
    debugPrint('🔍 [SOS] getNearbySosCalls başlatılıyor: $latitude, $longitude, ${radiusKm}km');
    
    // Tüm aktif çağrıları getir
    final allActiveCalls = await _repository.getActiveSosCalls(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );

    debugPrint('📊 [SOS] Tüm aktif çağrılar: ${allActiveCalls.length} adet');

    // Kullanıcının kendi çağrısını filtrele
    final isPremium = PremiumManager.instance.isPremium;
    String? currentUserId;
    
    if (isPremium) {
      currentUserId = PlatformAuthService.userId;
      debugPrint('👤 [SOS] Premium kullanıcı ID: $currentUserId');
    } else {
      currentUserId = await _getOrCreateAnonymousUserId();
      debugPrint('👤 [SOS] Free kullanıcı (anonymous) ID: $currentUserId');
    }

    // Kendi çağrısını filtrele
    final nearbyCalls = currentUserId != null
        ? allActiveCalls.where((call) {
            final isOwnCall = call.userId == currentUserId;
            if (isOwnCall) {
              debugPrint('🚫 [SOS] Kendi çağrısı filtrelendi: ${call.id}');
            }
            return !isOwnCall;
          }).toList()
        : allActiveCalls;

    debugPrint('✅ [SOS] Filtrelenmiş yakındaki çağrılar: ${nearbyCalls.length} adet');

    // Mesafeye göre sırala (en yakından en uzağa)
    nearbyCalls.sort((a, b) {
      final distA = Geolocator.distanceBetween(
        latitude,
        longitude,
        a.location.latitude,
        a.location.longitude,
      );
      final distB = Geolocator.distanceBetween(
        latitude,
        longitude,
        b.location.latitude,
        b.location.longitude,
      );
      return distA.compareTo(distB);
    });

    return nearbyCalls;
  }

  /// Yakındaki aktif SOS çağrılarını dinle (realtime)
  /// Kullanıcının kendi çağrısını filtreler
  Stream<List<SosCallEntity>> watchNearbySosCalls({
    required double latitude,
    required double longitude,
    double radiusKm = 30.0,
  }) async* {
    // Kullanıcı ID'sini al
    String? currentUserId;
    final isPremium = PremiumManager.instance.isPremium;
    
    if (isPremium) {
      currentUserId = PlatformAuthService.userId;
    } else {
      currentUserId = await _getOrCreateAnonymousUserId();
    }
    
    // Repository stream'ini dinle ve kendi çağrısını filtrele
    await for (final sosCalls in _repository.watchActiveSosCalls(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    )) {
      // Kendi çağrısını filtrele
      final filteredCalls = currentUserId != null
          ? sosCalls.where((call) => call.userId != currentUserId).toList()
          : sosCalls;
      
      // Mesafeye göre sırala
      filteredCalls.sort((a, b) {
        final distA = Geolocator.distanceBetween(
          latitude,
          longitude,
          a.location.latitude,
          a.location.longitude,
        );
        final distB = Geolocator.distanceBetween(
          latitude,
          longitude,
          b.location.latitude,
          b.location.longitude,
        );
        return distA.compareTo(distB);
      });
      
      yield filteredCalls;
    }
  }

  /// Premium kullanıcılar için geçmiş SOS çağrılarını getir
  /// Free kullanıcılar için boş liste döner
  Future<List<SosCallEntity>> getUserSosHistory() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (!isPremium) {
      // Free kullanıcılar için geçmiş yok
      return [];
    }

    final userId = PlatformAuthService.userId;
    if (userId == null) {
      return [];
    }

    // Premium: Tüm çağrıları getir (aktif, tamamlanan, iptal edilen)
    return await _repository.getUserSosCalls(userId);
  }

  /// GRUP ENTEGRASYONU: SOS gönderildiğinde tüm gruplarda durumu "needHelp" yap ve bildirim gönder
  Future<void> _notifyGroupsAboutSOS(
    String userId,
    String userName,
    double latitude,
    double longitude,
  ) async {
    try {
      // Service locator'dan grup servislerini al
      if (!sl.isRegistered<GroupRepository>()) {
        debugPrint('⚠️ [SOS] GroupRepository service locator\'da kayıtlı değil, grup bildirimleri gönderilemedi');
        return;
      }

      final groupRepository = sl<GroupRepository>();
      final groups = await groupRepository.getUserGroups(userId);

      if (groups.isEmpty) {
        debugPrint('ℹ️ [SOS] Kullanıcının hiç grubu yok, grup bildirimi gönderilmedi');
        return;
      }

      debugPrint('📢 [SOS] ${groups.length} grupta bildirim gönderiliyor...');

      final safetyService = sl<GroupSafetyStatusService>();

      // Her grup için işlem yap
      for (final group in groups) {
        try {
          // 1. Güvenlik durumunu "needHelp" olarak güncelle
          await safetyService.reportSafetyStatus(
            groupId: group.id,
            memberId: userId,
            memberName: userName,
            status: SafetyStatus.needHelp,
            notifyGroup: true, // Bildirim gönder
          );

          debugPrint('✅ [SOS] Grup ${group.name}: Durum "needHelp" olarak güncellendi ve bildirim gönderildi');
        } catch (e) {
          debugPrint('❌ [SOS] Grup ${group.name} bildirim hatası: $e');
          // Bir grup hatası diğerlerini etkilemez, devam et
        }
      }

      debugPrint('✅ [SOS] Tüm gruplarda bildirim işlemi tamamlandı');
    } catch (e) {
      debugPrint('❌ [SOS] Grup entegrasyonu hatası: $e');
      // Hata olsa bile SOS gönderilmiş sayılır, devam et
    }
  }

  /// GRUP ENTEGRASYONU: SOS iptal/tamamlandığında tüm gruplarda durumu "safe" yap ve bildirim gönder
  Future<void> _notifyGroupsAboutSOSResolved(
    String userId,
    String userName,
  ) async {
    try {
      // Service locator'dan grup servislerini al
      if (!sl.isRegistered<GroupRepository>()) {
        debugPrint('⚠️ [SOS] GroupRepository service locator\'da kayıtlı değil, grup bildirimleri gönderilemedi');
        return;
      }

      final groupRepository = sl<GroupRepository>();
      final groups = await groupRepository.getUserGroups(userId);

      if (groups.isEmpty) {
        debugPrint('ℹ️ [SOS] Kullanıcının hiç grubu yok, grup bildirimi gönderilmedi');
        return;
      }

      debugPrint('📢 [SOS] ${groups.length} grupta çözüldü bildirimi gönderiliyor...');

      final safetyService = sl<GroupSafetyStatusService>();

      // Her grup için işlem yap
      for (final group in groups) {
        try {
          // 1. Güvenlik durumunu "safe" olarak güncelle
          await safetyService.reportSafetyStatus(
            groupId: group.id,
            memberId: userId,
            memberName: userName,
            status: SafetyStatus.safe,
            notifyGroup: true, // Bildirim gönder
          );

          debugPrint('✅ [SOS] Grup ${group.name}: Durum "safe" olarak güncellendi ve bildirim gönderildi');
        } catch (e) {
          debugPrint('❌ [SOS] Grup ${group.name} bildirim hatası: $e');
          // Bir grup hatası diğerlerini etkilemez, devam et
        }
      }

      debugPrint('✅ [SOS] Tüm gruplarda çözüldü bildirimi tamamlandı');
    } catch (e) {
      debugPrint('❌ [SOS] Grup entegrasyonu hatası: $e');
      // Hata olsa bile devam et
    }
  }

  /// Temizlik
  void dispose() {
    _stopLocationUpdateTimer();
  }
}
